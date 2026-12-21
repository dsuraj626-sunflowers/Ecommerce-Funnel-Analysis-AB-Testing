-- MySQL Workbench. Create once if your account can create routines.
USE shoplab_sep26;
DELIMITER $$
CREATE PROCEDURE shop_segment(IN chosen_device VARCHAR(10), IN chosen_channel VARCHAR(12))
BEGIN
 SELECT COUNT(*) AS visits,SUM(cart) AS carts,SUM(checkout) AS checkouts,
 SUM(purchase) AS purchases,ROUND(100*AVG(purchase),2) AS conversion_pct
 FROM shop_funnel
 WHERE (chosen_device IS NULL OR device=chosen_device)
 AND (chosen_channel IS NULL OR channel=chosen_channel);
END$$
DELIMITER ;
CALL shop_segment('Mobile','Social');
CALL shop_segment(NULL,NULL);
