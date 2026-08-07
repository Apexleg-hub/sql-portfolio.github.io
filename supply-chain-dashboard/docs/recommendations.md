# Strategic Recommendations

These recommendations are the kind of narrative a supply chain analyst would attach to this dashboard for a management audience. Each one is directly supported by a query in this repository.

## Reduce inventory carrying costs
Slow-moving and discontinued stock identified in business questions 4 and 10 should be reviewed for markdown, transfer, or liquidation. Combine with the days-on-hand KPI to separate genuinely dead stock from seasonal lulls before acting.

## Improve supplier performance
Suppliers flagged in business question 12 (highest late-delivery rate) and question 52 (high spend, below-average rating) are the two lists to bring into a quarterly business review. Renegotiate service-level terms with high-spend, low-rating suppliers first, since that is where the leverage and the exposure are both largest.

## Optimize warehouse utilization
Warehouses above 85 percent utilization (business question 6) are near-term capacity risks; the expansion candidate list in business question 51 pairs utilization with inventory value so capital goes to the location with the most at stake.

## Shorten delivery times
Regions with the highest shipping delays (business question 23) and warehouses with the longest processing time (question 24) are the two levers available: one is a carrier and routing problem, the other is an internal operations problem, and they should not be solved with the same fix.

## Lower transportation costs
Routes priced well above the network average (business question 54) are the most defensible renegotiation targets, since the comparison is against comparable lanes rather than an arbitrary benchmark.

## Improve customer satisfaction
Products with high return rates (business question 32) and customers with high return rates (question 36) point to two different root causes: product quality and expectation mismatch. Separate investigations for each will produce more useful fixes than one shared workstream.

## Strengthen demand forecasting
The seasonal demand query (business question 34) should feed directly into the reorder point calculation for seasonal SKUs; a flat reorder point across the year is why seasonal products show up disproportionately in both the stock-out and overstock lists.

## Increase supply chain resilience
Single-sourced products (business question 46) and the single-supplier spend concentration figure (business question 58) together define the resilience gap. A practical target is to dual-source any single-sourced product that also appears in the top 20 percent of revenue-driving products.
