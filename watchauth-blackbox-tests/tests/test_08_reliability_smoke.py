"""Basic reliability: repeated operations remain consistent."""


def test_idempotent_health_sequence(http, base_url):
    for _ in range(10):
        r = http.get(f"{base_url}/actuator/health", timeout=10)
        assert r.status_code == 200
        assert r.json().get("status") == "UP"
