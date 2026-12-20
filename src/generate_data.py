
import random
import pandas as pd
from faker import Faker
from pathlib import Path

# ==========================================
# 1. INITIAL SETUP
# ==========================================

random.seed(42)
Faker.seed(42)

fake = Faker("en_IN")

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"
DATA_DIR.mkdir(exist_ok=True)

# Remove previous CSV files so we generate exactly five
for old_file in DATA_DIR.glob("*.csv"):
    old_file.unlink()

today = pd.Timestamp.today().normalize()

locations = [
    ("Mumbai", "Maharashtra"),
    ("Pune", "Maharashtra"),
    ("Nashik", "Maharashtra"),
    ("Nagpur", "Maharashtra"),
    ("Delhi", "Delhi"),
    ("Jaipur", "Rajasthan"),
    ("Ahmedabad", "Gujarat"),
    ("Bengaluru", "Karnataka"),
    ("Hyderabad", "Telangana"),
    ("Chennai", "Tamil Nadu")
]

# ==========================================
# 2. CUSTOMERS - 300 + 1 DUPLICATE
# ==========================================

customers = []

for i in range(1, 301):

    city, state = random.choice(locations)

    customers.append({
        "customer_id": f"CUST{i:04d}",
        "customer_name": fake.name(),
        "email": fake.email(),
        "phone": str(random.randint(6000000000, 9999999999)),
        "address": fake.street_address(),
        "city": city,
        "state": state,
        "pincode": str(random.randint(400001, 799999)),
        "registration_date": fake.date_between(
            start_date="-3y",
            end_date="today"
        )
    })

customers_df = pd.DataFrame(customers)

# Intentional quality issues
customers_df.loc[5, "email"] = None
customers_df.loc[15, "email"] = "invalid-email"

# One duplicate customer record
customers_df = pd.concat(
    [customers_df, customers_df.iloc[[20]]],
    ignore_index=True
)

customers_df.to_csv(
    DATA_DIR / "customers.csv",
    index=False
)


# ==========================================
# 3. PRODUCTS - 50
# ==========================================

product_catalog = {
    "Electronics": {
        "names": [
            "Wireless Headphones", "Bluetooth Speaker",
            "Wireless Mouse", "USB Keyboard", "Power Bank",
            "Smart Watch", "LED Monitor", "Web Camera",
            "Laptop Stand", "USB Hub"
        ],
        "price": (400, 25000),
        "weight": (0.2, 8)
    },

    "Home Appliances": {
        "names": [
            "Electric Kettle", "Mixer Grinder",
            "Table Fan", "Room Heater", "Air Purifier",
            "Vacuum Cleaner", "Induction Cooktop",
            "Toaster", "Water Purifier", "Steam Iron"
        ],
        "price": (800, 18000),
        "weight": (1, 15)
    },

    "Office Supplies": {
        "names": [
            "Printer Paper Pack", "Office Chair",
            "Desk Organizer", "Notebook Set",
            "Whiteboard", "Stapler", "File Folder Pack",
            "Desk Lamp", "Pen Set", "Calculator"
        ],
        "price": (50, 12000),
        "weight": (0.1, 20)
    },

    "Fashion": {
        "names": [
            "Cotton T-Shirt", "Formal Shirt",
            "Running Shoes", "Backpack", "Leather Wallet",
            "Sports Jacket", "Casual Jeans",
            "Travel Bag", "Wrist Watch", "Sunglasses"
        ],
        "price": (300, 8000),
        "weight": (0.1, 5)
    },

    "Furniture": {
        "names": [
            "Study Table", "Bookshelf", "Dining Chair",
            "Coffee Table", "Storage Cabinet",
            "Office Desk", "Bedside Table",
            "Shoe Rack", "Folding Chair", "TV Unit"
        ],
        "price": (1500, 30000),
        "weight": (5, 40)
    }
}

products = []

product_number = 1

for category, details in product_catalog.items():

    for product_name in details["names"]:

        products.append({
            "product_id": f"PROD{product_number:04d}",
            "product_name": product_name,
            "category": category,
            "unit_price": round(
                random.uniform(*details["price"]), 2
            ),
            "weight_kg": round(
                random.uniform(*details["weight"]), 2
            )
        })

        product_number += 1

products_df = pd.DataFrame(products)

products_df.to_csv(
    DATA_DIR / "products.csv",
    index=False
)


# ==========================================
# 4. INVENTORY - 500
# 10 WAREHOUSES x 50 PRODUCTS
# ==========================================

inventory = []

for warehouse_number, (city, state) in enumerate(
    locations, start=1
):

    warehouse_id = f"WH{warehouse_number:03d}"

    for _, product in products_df.iterrows():

        stock = random.randint(30, 500)
        reserved = random.randint(0, min(30, stock))

        inventory.append({
            "inventory_id": f"INV{len(inventory) + 1:05d}",
            "warehouse_id": warehouse_id,
            "warehouse_name": f"{city} Distribution Centre",
            "warehouse_city": city,
            "warehouse_state": state,
            "product_id": product["product_id"],
            "stock_quantity": stock,
            "reserved_quantity": reserved,
            "reorder_level": random.choice([20, 30, 50, 75, 100]),
            "last_updated": (
                today - pd.Timedelta(
                    days=random.randint(0, 30)
                )
            ).date()
        })

inventory_df = pd.DataFrame(inventory)

# Intentional quality issues
inventory_df.loc[10, "stock_quantity"] = -5
inventory_df.loc[25, "reorder_level"] = None

inventory_df.to_csv(
    DATA_DIR / "inventory.csv",
    index=False
)


# ==========================================
# 5. ORDERS - 2000
# ==========================================

orders = []

customer_ids = customers_df.iloc[:300][
    "customer_id"
].tolist()

product_ids = products_df["product_id"].tolist()

product_prices = products_df.set_index(
    "product_id"
)["unit_price"].to_dict()

order_statuses = [
    "Pending",
    "Confirmed",
    "Processing",
    "Shipped",
    "Delivered",
    "Cancelled"
]

status_weights = [10, 15, 15, 20, 35, 5]

for i in range(1, 2001):

    order_date = (
        today - pd.Timedelta(
            days=random.randint(0, 180)
        )
    )

    customer_id = random.choice(customer_ids)
    product_id = random.choice(product_ids)

    quantity = random.randint(1, 10)
    unit_price = product_prices[product_id]

    order_status = random.choices(
        order_statuses,
        weights=status_weights,
        k=1
    )[0]

    orders.append({
        "order_id": f"ORD{i:05d}",
        "customer_id": customer_id,
        "product_id": product_id,
        "quantity": quantity,
        "unit_price": unit_price,
        "total_amount": round(
            quantity * unit_price, 2
        ),
        "order_date": order_date.date(),
        "order_status": order_status
    })

orders_df = pd.DataFrame(orders)

# Intentional quality issues
orders_df.loc[5, "quantity"] = -2
orders_df.loc[15, "customer_id"] = "CUST9999"
orders_df.loc[25, "order_status"] = "Unknown"
orders_df.loc[35, "unit_price"] = None

orders_df.to_csv(
    DATA_DIR / "orders.csv",
    index=False
)


# ==========================================
# 6. SHIPMENTS
# Only dispatched and delivered orders
# ==========================================

shipments = []

eligible_orders = orders_df[
    orders_df["order_status"].isin(["Shipped", "Delivered"])
]

carriers = [
    "Blue Dart",
    "Delhivery",
    "DTDC",
    "Ecom Express",
    "XpressBees"
]

for _, order in eligible_orders.iterrows():

    warehouse_number = random.randint(1, len(locations))
    city, state = locations[warehouse_number - 1]

    dispatch_date = (
        pd.Timestamp(order["order_date"])
        + pd.Timedelta(days=random.randint(1, 3))
    )

    expected_delivery = (
        dispatch_date + pd.Timedelta(days=random.randint(2, 6))
    )

    if order["order_status"] == "Delivered":

        delivery_status = "Delivered"

        # Actual delivery date is on or before today
        delivery_date = min(
            expected_delivery,
            today
        )

        delivery_attempts = random.choices(
            [1, 2, 3],
            weights=[75, 20, 5],
            k=1
        )[0]

    else:

        delivery_status = random.choice([
            "In Transit",
            "Out for Delivery"
        ])

        delivery_date = None
        delivery_attempts = 0

    shipments.append({
        "shipment_id": f"SHP{len(shipments) + 1:05d}",
        "order_id": order["order_id"],
        "warehouse_id": f"WH{warehouse_number:03d}",
        "warehouse_city": city,
        "warehouse_state": state,
        "transport_partner": random.choice(carriers),
        "tracking_number": f"TRK{len(shipments) + 1:08d}",
        "dispatch_date": dispatch_date.date(),
        "expected_delivery_date": expected_delivery.date(),
        "delivery_date": (
            delivery_date.date()
            if delivery_date is not None
            else None
        ),
        "delivery_status": delivery_status,
        "delivery_attempts": delivery_attempts
    })

shipments_df = pd.DataFrame(shipments)

# Intentional quality issues
if len(shipments_df) > 40:
    shipments_df.loc[20, "delivery_status"] = "Unknown"
    shipments_df.loc[30, "delivery_attempts"] = 0

shipments_df.to_csv(
    DATA_DIR / "shipments.csv",
    index=False
)


# ==========================================
# 7. FINAL SUMMARY
# ==========================================

print("\nSMART LOGISTICS DATA GENERATION COMPLETED")

print("\nDATASET RECORD COUNTS")

print("Customers:", len(customers_df))
print("Products:", len(products_df))
print("Inventory:", len(inventory_df))
print("Orders:", len(orders_df))
print("Shipments:", len(shipments_df))

total_records = (
    len(customers_df)
    + len(products_df)
    + len(inventory_df)
    + len(orders_df)
    + len(shipments_df)
)

print("\nTOTAL RECORDS:", total_records)

print("\nGENERATED CSV FILES")

for file in sorted(DATA_DIR.glob("*.csv")):
    print(file.name)

print("\nCUSTOMER SAMPLE")
print(customers_df.head(3).to_string(index=False))

print("\nPRODUCT SAMPLE")
print(products_df.head(3).to_string(index=False))

print("\nORDER SAMPLE")
print(orders_df.head(3).to_string(index=False))

print("\nSHIPMENT SAMPLE")
print(shipments_df.head(3).to_string(index=False))
