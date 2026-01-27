import argparse
import pandas as pd
import sys

def analyze_prices(file_path):
    """
    Analyzes housing price data to calculate peak, current, and drawdown.
    Expected CSV format: Date, Price
    """
    try:
        df = pd.read_csv(file_path)
        
        # Ensure correct data types
        df['Date'] = pd.to_datetime(df['Date'])
        df['Price'] = pd.to_numeric(df['Price'])
        
        # Sort by date
        df = df.sort_values('Date')
        
        if df.empty:
            print("Error: No data found.")
            return

        peak_price = df['Price'].max()
        current_price = df['Price'].iloc[-1]
        
        # Calculate drawdown
        drawdown = (peak_price - current_price) / peak_price
        
        print(f"Analysis Result:")
        print(f"----------------")
        print(f"Peak Price: {peak_price}")
        print(f"Current Price: {current_price}")
        print(f"Max Drawdown from Peak: {drawdown:.2%}")
        
        # Simple trend (first vs last)
        start_price = df['Price'].iloc[0]
        period_change = (current_price - start_price) / start_price
        print(f"Change over period: {period_change:.2%}")
        
    except Exception as e:
        print(f"Error analyzing data: {e}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Analyze housing price trends.")
    parser.add_argument("file_path", help="Path to the CSV file containing transaction data (Date, Price).")
    args = parser.parse_args()
    
    analyze_prices(args.file_path)
