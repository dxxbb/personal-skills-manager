import argparse
import pandas as pd
import matplotlib.pyplot as plt
import sys

def visualize_prices(file_path, output_path):
    """
    Visualizes housing price trends.
    Expected CSV format: Date, Price
    """
    try:
        df = pd.read_csv(file_path)
        
        # Ensure correct data types
        df['Date'] = pd.to_datetime(df['Date'])
        df['Price'] = pd.to_numeric(df['Price'])
        
        df = df.sort_values('Date')
        
        plt.figure(figsize=(10, 6))
        plt.plot(df['Date'], df['Price'], marker='o', linestyle='-')
        plt.title('Housing Price Trend')
        plt.xlabel('Date')
        plt.ylabel('Price')
        plt.grid(True)
        
        plt.savefig(output_path)
        print(f"Plot saved to {output_path}")
        
    except Exception as e:
        print(f"Error visualizing data: {e}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Visualize housing price trends.")
    parser.add_argument("file_path", help="Path to the CSV file containing transaction data (Date, Price).")
    parser.add_argument("output_path", help="Path to save the output plot image.")
    args = parser.parse_args()
    
    visualize_prices(args.file_path, args.output_path)
