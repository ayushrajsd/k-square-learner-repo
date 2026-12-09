"""Basic API tests. They need a reachable Postgres (DATABASE_URL)."""

from fastapi.testclient import TestClient

from app.main import app


def test_health_and_ready():
    with TestClient(app) as client:
        assert client.get("/health").json() == {"status": "ok"}
        assert client.get("/ready").status_code == 200


def test_create_and_get_claim():
    with TestClient(app) as client:
        new = {"policy_number": "MM-POL-99999", "customer_name": "Test User",
               "claim_type": "motor", "amount": "1000.50", "description": "test"}
        created = client.post("/claims", json=new)
        assert created.status_code == 201
        claim_id = created.json()["id"]
        fetched = client.get(f"/claims/{claim_id}").json()
        assert fetched["status"] == "submitted"
        assert fetched["customer_name"] == "Test User"


def test_rejects_bad_claims():
    with TestClient(app) as client:
        assert client.post("/claims", json={"policy_number": "MM-1", "customer_name": "X",
                                            "claim_type": "pets", "amount": "10"}).status_code == 422
        assert client.post("/claims", json={"policy_number": "MM-POL-1", "customer_name": "X",
                                            "claim_type": "motor", "amount": "-5"}).status_code == 422


def test_crash_endpoint_hidden_by_default():
    with TestClient(app) as client:
        assert client.post("/admin/crash").status_code == 404
