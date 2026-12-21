-- MySQL 8. Run after setup. These SELECTs and two project views leave the source tables unchanged.
USE shoplab_sep26;

-- 1. Raw volume and extra copies. The subtraction assumes event IDs are present.
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT event_id) AS unique_events,
       COUNT(DISTINCT visit_id) AS visits,
       COUNT(*) - COUNT(DISTINCT event_id) AS extra_rows
FROM events_raw;

-- 2. Repeated IDs and NULL counts
SELECT event_id, COUNT(*) AS frequency FROM events_raw
GROUP BY event_id HAVING COUNT(*)>1 ORDER BY frequency DESC,event_id;
SELECT COUNT(*)-COUNT(event_id) AS missing_event,
       COUNT(*)-COUNT(visit_id) AS missing_visit,
       COUNT(*)-COUNT(event_ts) AS missing_time,
       COUNT(*)-COUNT(stage) AS missing_stage FROM events_raw;

-- 3. Conflicting payloads must return zero rows before deduplication.
SELECT event_id FROM events_raw GROUP BY event_id
HAVING COUNT(DISTINCT visit_id)>1 OR COUNT(DISTINCT stage)>1 OR COUNT(DISTINCT event_ts)>1;

-- Exact ties can be taken in either order because all four fields match.
CREATE OR REPLACE VIEW shop_events AS
WITH numbered AS (
 SELECT e.*, ROW_NUMBER() OVER(PARTITION BY event_id,visit_id,event_ts,stage ORDER BY event_id) AS copy_no
 FROM events_raw e
)
SELECT event_id, visit_id, event_ts, stage FROM numbered WHERE copy_no=1;

-- 4. Orphans in either direction. Both counts should be zero.
SELECT COUNT(*) AS unmatched_events FROM shop_events e LEFT JOIN visits v
ON e.visit_id=v.visit_id WHERE v.visit_id IS NULL;
SELECT COUNT(*) AS missing_views FROM visits v WHERE NOT EXISTS
(SELECT 1 FROM shop_events e WHERE e.visit_id=v.visit_id AND e.stage='view');

-- 5. Check the one-event-per-stage assumption. Expect no exceptions.
WITH sequence_check AS (
 SELECT e.*, ROW_NUMBER() OVER (PARTITION BY visit_id ORDER BY event_ts,event_id) AS seq,
 LAG(event_ts) OVER (PARTITION BY visit_id ORDER BY event_ts,event_id) AS prior_time
 FROM shop_events e
)
SELECT * FROM sequence_check WHERE prior_time>=event_ts OR seq <>
 CASE stage WHEN 'view' THEN 1 WHEN 'cart' THEN 2 WHEN 'checkout' THEN 3 WHEN 'purchase' THEN 4 ELSE 0 END;

-- 6. One row per visit. Preserve non-buyers.
CREATE OR REPLACE VIEW shop_funnel AS
WITH t AS (
 SELECT visit_id,
 MIN(CASE WHEN stage='view' THEN event_ts END) AS viewed,
 MIN(CASE WHEN stage='cart' THEN event_ts END) AS carted,
 MIN(CASE WHEN stage='checkout' THEN event_ts END) AS started,
 MIN(CASE WHEN stage='purchase' THEN event_ts END) AS paid
 FROM shop_events GROUP BY visit_id
)
SELECT v.*, DATE(t.viewed) AS visit_day,
 CASE WHEN viewed<carted THEN 1 ELSE 0 END AS cart,
 CASE WHEN viewed<carted AND carted<started THEN 1 ELSE 0 END AS checkout,
 CASE WHEN viewed<carted AND carted<started AND started<paid THEN 1 ELSE 0 END AS purchase
FROM visits v LEFT JOIN t ON v.visit_id=t.visit_id;

-- 7. Channel, device, and overall KPIs. All rate outputs here are percentages.
WITH segments AS (
 SELECT 'All' AS segment_type,'All' AS segment,cart,checkout,purchase FROM shop_funnel
 UNION ALL SELECT 'Device',device,cart,checkout,purchase FROM shop_funnel
 UNION ALL SELECT 'Channel',channel,cart,checkout,purchase FROM shop_funnel
), totals AS (
 SELECT segment_type,segment,COUNT(*) AS visits,SUM(cart) AS carts,
 SUM(checkout) AS checkouts,SUM(purchase) AS buyers
 FROM segments GROUP BY segment_type,segment
)
SELECT *,ROUND(100.0*buyers/visits,2) AS conversion_pct,
 ROUND(100.0*carts/visits,2) AS cart_pct,
 ROUND(100.0*checkouts/NULLIF(carts,0),2) AS checkout_per_cart_pct,
 ROUND(100.0*(carts-buyers)/NULLIF(carts,0),2) AS cart_abandonment_pct,
 ROUND(100.0*buyers/NULLIF(checkouts,0),2) AS completion_pct,
 DENSE_RANK() OVER(PARTITION BY segment_type ORDER BY 1.0*buyers/visits DESC) AS conversion_rank
FROM totals ORDER BY segment_type,conversion_rank;

-- 8. Conditional timing, only for visits reaching the next step.
WITH transitions AS (
 SELECT stage,event_ts,LEAD(event_ts) OVER(PARTITION BY visit_id ORDER BY event_ts,event_id) AS next_time
 FROM shop_events
)
SELECT stage,COUNT(next_time) AS progressed,
 ROUND(AVG(TIMESTAMPDIFF(SECOND,event_ts,next_time)),1) AS mean_seconds_to_next
FROM transitions WHERE next_time IS NOT NULL GROUP BY stage;

-- 9. Daily trend, attributed to date of first view.
WITH daily AS (
 SELECT visit_day,COUNT(*) AS visits,SUM(purchase) AS buyers FROM shop_funnel GROUP BY visit_day
)
SELECT *,ROUND(100.0*buyers/visits,2) AS conversion_pct,
 buyers-LAG(buyers) OVER(ORDER BY visit_day) AS buyer_change FROM daily ORDER BY visit_day;

-- 10. Test assignment check, then intention-to-treat summary.
SELECT COUNT(*) AS assignment_errors FROM shop_funnel
WHERE (device='Mobile' AND checkout=1 AND variant NOT IN ('A','B'))
 OR ((device<>'Mobile' OR checkout=0) AND variant IN ('A','B')) OR variant IS NULL;
SELECT variant,COUNT(*) AS assigned,SUM(purchase) AS buyers,
 ROUND(100.0*AVG(purchase),4) AS completion_pct
FROM shop_funnel WHERE variant IN ('A','B') GROUP BY variant;

-- 11. Stage losses. The baseline has no preceding stage.
WITH counts AS (
 SELECT stage,COUNT(DISTINCT visit_id) AS visits,
 CASE stage WHEN 'view' THEN 1 WHEN 'cart' THEN 2 WHEN 'checkout' THEN 3 ELSE 4 END AS step_no
 FROM shop_events GROUP BY stage
), steps AS (
 SELECT *,LAG(visits) OVER(ORDER BY step_no) AS previous_visits FROM counts
)
SELECT stage,visits,previous_visits-visits AS lost,
 ROUND(100.0*visits/NULLIF(previous_visits,0),2) AS step_pct FROM steps ORDER BY step_no;
