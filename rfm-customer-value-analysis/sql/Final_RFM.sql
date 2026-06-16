/*
 * 该SQL代码内容为对已经完成清洗数据进行RFM定义和用户分层
 * The SQL code performs RFM indicator definition and user grouping based on fully cleaned data.
 */
WITH rfm_base AS (
    SELECT 
        CustomerID,
        COUNT(DISTINCT InvoiceNo)  AS F,
        ROUND(SUM(TotalPrice), 2)  AS M,
        MAX(InvoiceDate)           AS last_order_date
    FROM RFM_Online_Retail_cleaned
    GROUP BY CustomerID
),/*第一个cte:根据customer ID字段进行 RFM的定义*/

rfm_raw AS (
    SELECT 
        CustomerID,
        CAST(JULIANDAY('2011-12-10') - JULIANDAY(last_order_date) AS INTEGER) AS R,
        F,
        M
    FROM rfm_base
),/*第二个cte:在前面查询的基础上，单独抽离需要的字段*/

rfm_raw1 AS(
    SELECT 
        CustomerID,
        R, F, M,
        CASE 
          WHEN R <= 13 THEN 5
          WHEN R <= 32 THEN 4
          WHEN R <= 71 THEN 3
          WHEN R <= 179 THEN 2
          ELSE 1
        END AS R_score,
        CASE 
          WHEN F >= 6 THEN 5
          WHEN F >= 3 THEN 4
          WHEN F = 2   THEN 3
          WHEN F = 1   THEN 2
          ELSE 1
        END AS F_score,
        CASE 
          WHEN M >= 2055 THEN 5
          WHEN M >= 933  THEN 4
          WHEN M >= 487  THEN 3
          WHEN M >= 249  THEN 2
          ELSE 1
        END AS M_score
    FROM rfm_raw
    ORDER BY M DESC),/*第三个cte:利用case when对每个用户的RFM值进行打分，统一标准*/

rfm_level AS(
    SELECT *, 
        CASE WHEN R_score >= (SELECT AVG(R_score) FROM rfm_raw1) THEN '高'ELSE'低' END AS R_level, 
        CASE WHEN F_score >= (SELECT AVG(F_score) FROM rfm_raw1) THEN '高'ELSE'低' END AS F_level,
        CASE WHEN M_score >= (SELECT AVG(M_score) FROM rfm_raw1) THEN '高'ELSE'低' END AS M_level
    FROM rfm_raw1
),/*第四个cte:根据用户得分，贴上各维度的水平标签*/

rfm_result AS (
    SELECT CustomerID,R,F,M,R_score,F_score,M_score, 
    CASE 
        WHEN R_level = '高' AND F_level = '高' AND M_level = '高' THEN '重要价值客户'
        WHEN R_level = '高' AND F_level = '高' AND M_level = '低' THEN '重要发展客户'
        WHEN R_level = '高' AND F_level = '低' AND M_level = '高' THEN '重要保持客户'
        WHEN R_level = '高' AND F_level = '低' AND M_level = '低' THEN '重要挽留客户'
        WHEN R_level = '低' AND F_level = '高' AND M_level = '高' THEN '一般价值客户'
        WHEN R_level = '低' AND F_level = '高' AND M_level = '低' THEN '一般发展客户'
        WHEN R_level = '低' AND F_level = '低' AND M_level = '高' THEN '一般保持客户'
        WHEN R_level = '低' AND F_level = '低' AND M_level = '低' THEN '一般挽留客户'
        ELSE '其他'
    END AS User_value
    FROM rfm_level) /*第五个cte:根据各用户RFM的水平进行用户分层*/

SELECT User_value,COUNT(User_value) AS Quantity, 
    ROUND(COUNT(User_value)*100.0 / (SELECT COUNT(*) FROM rfm_result),2) AS Rate
FROM rfm_result
GROUP BY User_value
ORDER BY Quantity DESC;
