# Business Insights

The following insights are the kind of findings the queries in `sql/04_eda_queries.sql` and `sql/08_business_questions.sql` are designed to surface once run against the generated dataset. Treat these as example write-ups to pair with your own result screenshots.

1. Revenue concentrates in a small share of top-selling products — prioritize their inventory availability.
2. A handful of customers account for a disproportionate share of lifetime value — a VIP tier is justified.
3. Online stores show different basket sizes than physical stores, suggesting different merchandising strategies per channel.
4. Certain categories carry thinner margins despite high revenue — pricing review is warranted.
5. Promotional periods (e.g., Black Friday) drive large volume but compress margin — worth modeling profit, not just revenue, before repeating a promo.
6. Some regions have both high customer counts and low revenue per customer — an upsell opportunity.
7. A subset of products has never been sold — candidates for delisting or a targeted promotion.
8. Reorder-risk items cluster in specific stores, pointing to a supply-chain or demand-forecasting gap.
9. Repeat customers spend meaningfully more per order than one-time buyers — retention pays off.
10. Return rates vary meaningfully by category — quality or sizing issues may be category-specific.
11. Store staffing levels don't always track with order volume — some stores may be over- or under-staffed.
12. Employee average sale value varies widely — a coaching or incentive opportunity for underperformers.
13. Customer acquisition trends differ by region, informing where to expand marketing spend.
14. A meaningful share of customers haven't purchased in 6+ months — a churn-risk segment worth a win-back campaign.
15. Certain product pairs are frequently bought together — a cross-sell/bundle opportunity.
16. Payment method preference skews toward specific methods — checkout flow can be optimized accordingly.
17. Average order value differs by store — worth investigating what top-performing stores do differently.
18. Product margin percentage varies far more than revenue — margin-based ranking changes the "best seller" list.
19. Supplier discontinuation rates vary — some suppliers may have quality or reliability issues.
20. Inventory turnover ratios differ sharply by category — slow-turnover categories tie up working capital.
21. Month-over-month revenue shows clear seasonality — staffing and inventory planning should follow it.
22. A meaningful revenue share comes from promotional (discounted) sales — discount dependency is measurable and monitorable.
23. Customer age-group spend is uneven — marketing creative and channel choice can be tailored per segment.
24. Some stores show heavier promotional reliance than others — indicates inconsistent local pricing discipline.
25. Year-over-year growth is not uniform across categories — portfolio mix should shift toward growing categories.

> Pair each insight with the corresponding query result (screenshot or exported table) when publishing to GitHub, so recruiters can see the query → insight → recommendation chain.
