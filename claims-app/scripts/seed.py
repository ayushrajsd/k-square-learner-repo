"""Adds a few sample claims so there is something to look at.

Usage: python scripts/seed.py http://localhost:8000
"""

import sys

import httpx

BASE = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:8000"

SAMPLES = [
    {"policy_number": "MM-POL-10234", "customer_name": "Priya Nair", "claim_type": "motor",
     "amount": "45000.00", "description": "Rear bumper damage, parking lot"},
    {"policy_number": "MM-POL-20981", "customer_name": "Arjun Mehta", "claim_type": "health",
     "amount": "128500.00", "description": "Knee surgery, planned"},
    {"policy_number": "MM-POL-31877", "customer_name": "Fatima Shaikh", "claim_type": "property",
     "amount": "76000.00", "description": "Water leak from upstairs flat"},
    {"policy_number": "MM-POL-40112", "customer_name": "Rahul Verma", "claim_type": "travel",
     "amount": "18200.00", "description": "Lost baggage, Delhi to Singapore"},
]

for claim in SAMPLES:
    r = httpx.post(f"{BASE}/claims", json=claim, timeout=5)
    r.raise_for_status()
    print("created claim", r.json()["id"], claim["customer_name"])
