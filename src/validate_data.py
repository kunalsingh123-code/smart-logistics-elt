
import pandas as pd
from pathlib import Path

# ==========================================
# 1. LOAD DATASETS
# ==========================================

DATA_DIR = Path(__file__).resolve().parent.parent / "data"

customers = pd.read_csv(DATA_DIR / "customers.csv")
products = pd.read_csv(DATA_DIR / "products.csv")
inventory = pd.read_csv(DATA_DIR / "inventory.csv")
orders = pd.read_csv(DATA_DIR / "orders.csv")
shipments = pd.read_csv(DATA_DIR / "shipments.csv")

datasets = {
    "Customers": customers,
    "Products": products,
    "Inventory": inventory,
    "Orders": orders,
    "Shipments": shipments
}

# ==========================================
# 2. DATASET PROFILE
# ==========================================

print("\n========== DATASET PROFILE ==========")

total_records = 0

for name, df in datasets.items():
    print(f"\n{name}")
    print("Records:", len(df))
    print("Columns:", len(df.columns))
    print("Missing values:", df.isnull().sum().sum())
    print("Duplicate rows:", df.duplicated().sum())

    total_records += len(df)

print("\nTotal source records:", total_records)

# ==========================================
# 3. PRIMARY KEY CHECKS
# ==========================================

print("\n========== PRIMARY KEY CHECKS ==========")

primary_keys = {
    "Customers": (customers, "customer_id"),
    "Products": (products, "product_id"),
    "Inventory": (inventory, "inventory_id"),
    "Orders": (orders, "order_id"),
    "Shipments": (shipments, "shipment_id")
}

for name, (df, column) in primary_keys.items():
    print(
        f"{name} duplicate {column}:",
        df[column].duplicated().sum()
    )

# ==========================================
# 4. CUSTOMER EMAIL CHECKS
# ==========================================

print("\n========== CUSTOMER EMAIL CHECKS ==========")

missing_emails = customers["email"].isna().sum()

invalid_emails = customers[
    customers["email"].notna()
    & ~customers["email"].astype(str).str.match(
        r"^[\w.-]+@[\w.-]+\.\w+$"
    )
]

print("Missing customer emails:", missing_emails)
print("Invalid email formats:", len(invalid_emails))

# ==========================================
# 5. REFERENCE CHECKS
# ==========================================

print("\n========== REFERENCE CHECKS ==========")

valid_customer_ids = set(customers["customer_id"].dropna())
valid_product_ids = set(products["product_id"].dropna())
valid_order_ids = set(orders["order_id"].dropna())

invalid_customer_refs = orders[
    ~orders["customer_id"].isin(valid_customer_ids)
]

invalid_product_refs = orders[
    ~orders["product_id"].isin(valid_product_ids)
]

invalid_inventory_products = inventory[
    ~inventory["product_id"].isin(valid_product_ids)
]

invalid_shipment_orders = shipments[
    ~shipments["order_id"].isin(valid_order_ids)
]

print("Invalid customer references:", len(invalid_customer_refs))
print("Invalid product references in orders:", len(invalid_product_refs))
print("Invalid products in inventory:", len(invalid_inventory_products))
print("Invalid order references in shipments:", len(invalid_shipment_orders))

# ==========================================
# 6. BUSINESS RULE CHECKS
# ==========================================

print("\n========== BUSINESS RULE CHECKS ==========")

invalid_quantities = orders[
    orders["quantity"].isna() | (orders["quantity"] <= 0)
]

invalid_prices = orders[
    orders["unit_price"].isna() | (orders["unit_price"] <= 0)
]

# Correct inventory column names
negative_stock = inventory[
    inventory["stock_quantity"].isna()
    | (inventory["stock_quantity"] < 0)
]

reserved_greater_than_stock = inventory[
    inventory["reserved_quantity"].notna()
    & inventory["stock_quantity"].notna()
    & (
        inventory["reserved_quantity"]
        > inventory["stock_quantity"]
    )
]

# Zero attempts are valid for shipments not yet delivered.
invalid_delivery_attempts = shipments[
    shipments["delivery_status"].isin(["Delivered", "Failed"])
    & (
        shipments["delivery_attempts"].isna()
        | (shipments["delivery_attempts"] < 1)
    )
]

print("Invalid order quantities:", len(invalid_quantities))
print("Missing or invalid order prices:", len(invalid_prices))
print("Negative inventory stock:", len(negative_stock))
print(
    "Reserved stock greater than available stock:",
    len(reserved_greater_than_stock)
)
print("Invalid delivery attempts:", len(invalid_delivery_attempts))

# ==========================================
# 7. STATUS CHECKS
# ==========================================

print("\n========== STATUS CHECKS ==========")

valid_order_statuses = [
    "Pending",
    "Confirmed",
    "Processing",
    "Shipped",
    "Delivered",
    "Cancelled"
]

valid_delivery_statuses = [
    "In Transit",
    "Out for Delivery",
    "Delivered",
    "Failed"
]

invalid_order_statuses = orders[
    ~orders["order_status"].isin(valid_order_statuses)
]

invalid_delivery_statuses = shipments[
    ~shipments["delivery_status"].isin(valid_delivery_statuses)
]

print("Invalid order statuses:", len(invalid_order_statuses))
print("Invalid delivery statuses:", len(invalid_delivery_statuses))

# ==========================================
# 8. SHIPMENT CONSISTENCY
# ==========================================

print("\n========== SHIPMENT CONSISTENCY ==========")

eligible_orders = orders[
    orders["order_status"].isin(["Shipped", "Delivered"])
]

shipment_order_ids = set(shipments["order_id"].dropna())
eligible_order_ids = set(eligible_orders["order_id"].dropna())

missing_shipments = eligible_order_ids - shipment_order_ids

non_shipped_orders = shipments[
    ~shipments["order_id"].isin(eligible_order_ids)
]

print(
    "Shipped/delivered orders without shipment:",
    len(missing_shipments)
)

print(
    "Shipments linked to non-shipped orders:",
    len(non_shipped_orders)
)

# ==========================================
# 9. INVENTORY SUMMARY
# ==========================================

print("\n========== INVENTORY SUMMARY ==========")

inventory_summary = inventory.groupby("warehouse_id").agg(
    total_products=("product_id", "count"),
    total_stock=("stock_quantity", "sum"),
    total_reserved=("reserved_quantity", "sum")
).reset_index()

print(inventory_summary.to_string(index=False))

# ==========================================
# 10. ORDER SUMMARY
# ==========================================

print("\n========== ORDER SUMMARY ==========")

print(
    orders["order_status"]
    .value_counts(dropna=False)
    .to_string()
)

# ==========================================
# 11. SHIPMENT SUMMARY
# ==========================================

print("\n========== SHIPMENT SUMMARY ==========")

print(
    shipments["delivery_status"]
    .value_counts(dropna=False)
    .to_string()
)

# ==========================================
# 12. COMPLETION
# ==========================================

print("\n========== VALIDATION COMPLETED ==========")
print("All five source datasets have been profiled.")
print("Data-quality issues have been identified for Silver-layer cleaning.")
