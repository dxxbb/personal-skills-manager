---
name: housing-price-analysis
description: Expert real estate market analysis, including data collection strategies, trend analysis (drawdown, CAGR), and visualization. Use when the user wants to analyze housing prices, understand market trends in a specific area (e.g., Haidian), or visualize real estate transaction data.
---

# Housing Price Analysis Skill

This skill provides a systematic approach to analyzing housing price trends, from data collection to visualization.

## capabilities

1.  **Data Collection Strategy**: Guidance on how to gather transaction data (e.g., searching for "Haidian housing transaction list" or "recent real estate deals").
2.  **Trend Analysis**: Calculating key metrics like maximum drawdown, peak prices, and compound annual growth rate (CAGR).
3.  **Visualization**: Generating time-series plots to visualize price movements and drawdowns.

## Workflow

### 1. Define Analysis Goal

First, understand the specific region and time frame the user is interested in (e.g., "Haidian District, last 6 months").

### 2. Gather Data

Use the `search_web` tool to find transaction data. Look for:
- "Transaction lists" or "成交明细".
- "Monthly market reports" or "月报".
- Specific community names if mentioned.

**Data Format**: Ideally, try to structure the found data into a CSV-like format with columns: `Date`, `Price`, `Community`, `Area`.

### 3. Analyze Data

Use the `scripts/analyze_data.py` script to process the transaction data. This script calculates:
- Peak Price
- Current Price
- Max Drawdown
- Drawdown Duration

### 4. Visualize Trends

Use the `scripts/visualize_trends.py` script to generate a plot of the price trends. This helps in visually identifying the drawdown periods and recovery phases.

## Reference

- **Metrics**:
    - **Drawdown**: (Peak Price - Current Price) / Peak Price.
    - **CAGR**: (End Value / Start Value) ^ (1 / n) - 1.
