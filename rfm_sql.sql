SELECT
    DATE_FORMAT(STR_TO_DATE(order_time, '%Y-%m-%d %H:%i:%s'),'%Y-%m') AS month,
    channel,
    COUNT(DISTINCT user_id) AS uv,
    COUNT(DISTINCT order_id) AS order_cnt,
    SUM(payment) AS total_sales,
    ROUND(SUM(payment)/COUNT(DISTINCT order_id),2) AS avg_order_price
FROM order_detail
WHERE behavior = 'buy'
  AND payment > 0
  AND STR_TO_DATE(order_time, '%Y-%m-%d %H:%i:%s') BETWEEN '2017-11-01' AND '2017-12-31'
GROUP BY month, channel
ORDER BY month, total_sales DESC;


CREATE OR REPLACE VIEW v_order_sale_fact AS
SELECT
    order_id,
    item_id,
    user_id,
    category_id,
    payment,
    order_time
FROM order_detail
WHERE behavior = 'buy' AND payment > 0;


SELECT
    t.channel,
    COUNT(DISTINCT t.user_id) AS all_buy_user,
    SUM(IF(t.order_times >= 2, 1, 0)) AS repurchase_user,
    ROUND(SUM(IF(t.order_times >= 2, 1, 0)) / COUNT(DISTINCT t.user_id), 3) AS repurchase_rate
FROM (
    SELECT
        user_id,
        channel,
        COUNT(DISTINCT order_id) AS order_times
    FROM order_detail
    WHERE behavior = 'buy' AND payment > 0
    GROUP BY user_id, channel
) AS t
GROUP BY t.channel;


SELECT
    channel,
    COUNT(DISTINCT user_id) AS buy_users,
    COUNT(DISTINCT order_id) AS order_cnt,
    ROUND(COUNT(DISTINCT order_id)/COUNT(DISTINCT user_id),2) AS avg_order_per_user
FROM order_detail
WHERE behavior='buy' AND payment>0
GROUP BY channel;


SELECT
    channel,
    SUM(payment) AS channel_sales,
    ROUND(SUM(payment)/(SELECT SUM(payment) FROM order_detail WHERE behavior='buy' AND payment>0),3) AS sales_ratio
FROM order_detail
WHERE behavior='buy' AND payment>0
GROUP BY channel
ORDER BY channel_sales DESC;


SELECT
    category_id,
    COUNT(DISTINCT order_id) AS order_num,
    SUM(payment) AS cat_sales
FROM order_detail
WHERE behavior='buy' AND payment>0
GROUP BY category_id
ORDER BY cat_sales DESC;


-- 1. 按月渠道汇总
CREATE OR REPLACE VIEW v_channel_monthly AS
SELECT
    DATE_FORMAT(order_time, '%Y-%m') AS month,
    channel,
    COUNT(DISTINCT user_id) AS uv,
    COUNT(DISTINCT order_id) AS order_cnt,
    SUM(payment) AS total_sales,
    ROUND(SUM(payment) / COUNT(DISTINCT order_id), 2) AS avg_order_price
FROM order_detail
WHERE behavior = 'buy'
  AND payment > 0
  AND order_time >= '2017-11-01'
  AND order_time <= '2017-12-31 23:59:59'
GROUP BY DATE_FORMAT(order_time, '%Y-%m'), channel;


-- 2. 用户订单基础视图
CREATE OR REPLACE VIEW v_user_order_base AS
SELECT
    user_id,
    channel,
    COUNT(DISTINCT order_id) AS order_cnt
FROM order_detail
WHERE behavior = 'buy'
  AND payment > 0
  AND order_time >= '2017-11-01 00:00:00'
  AND order_time <= '2017-12-31 23:59:59'
GROUP BY user_id, channel;

-- 3. 渠道复购 & 人均订单
CREATE OR REPLACE VIEW v_channel_repurchase AS
SELECT
    channel,
    COUNT(DISTINCT user_id) AS total_user,
    SUM(order_cnt) AS total_order,
    ROUND(SUM(order_cnt) / COUNT(DISTINCT user_id), 2) AS avg_order_per_user
FROM v_user_order_base
GROUP BY channel;


-- 4. 渠道销售额占比
CREATE OR REPLACE VIEW v_channel_sales_ratio AS
SELECT
    ch.channel,
    ch.channel_sales,
    ROUND(ch.channel_sales / (
        SELECT SUM(payment)
        FROM order_detail
        WHERE behavior = 'buy'
          AND payment > 0
          AND order_time >= '2017-11-01 00:00:00'
          AND order_time <= '2017-12-31 23:59:59'
    ), 4) AS sales_ratio
FROM (
    SELECT
        channel,
        SUM(payment) AS channel_sales
    FROM order_detail
    WHERE behavior = 'buy'
      AND payment > 0
      AND order_time >= '2017-11-01 00:00:00'
      AND order_time <= '2017-12-31 23:59:59'
    GROUP BY channel
) ch;


-- 5. 热销类目
CREATE OR REPLACE VIEW v_hot_category AS
SELECT
    category_id,
    COUNT(DISTINCT order_id) AS order_cnt,
    SUM(payment) AS category_sales
FROM order_detail
WHERE behavior = 'buy'
  AND payment > 0
  AND order_time >= '2017-11-01 00:00:00'
  AND order_time <= '2017-12-31 23:59:59'
GROUP BY category_id;


-- 基础时间索引
CREATE INDEX idx_buy_base
ON order_detail (behavior, payment, order_time);

-- 渠道单独
CREATE INDEX idx_buy_channel
ON order_detail (behavior, payment, channel);

-- 类目单独
CREATE INDEX idx_buy_cat
ON order_detail (behavior, payment, category_id);

-- 用户单独
CREATE INDEX idx_buy_user
ON order_detail (behavior, payment, user_id);

-- 订单 id
CREATE INDEX idx_orderid
ON order_detail (order_id);
