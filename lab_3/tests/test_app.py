import pytest

from app import app


@pytest.fixture
def client():
    return app.test_client()


def test_health(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_index_lists_endpoints(client):
    assert client.get("/").get_json()["endpoints"] == ["/health", "/info"]


def test_info_fields(client):
    data = client.get("/info").get_json()
    assert {"hostname", "python", "system", "pid", "uptime_seconds"} <= data.keys()
    assert data["uptime_seconds"] >= 0


def test_unknown_route_is_404(client):
    assert client.get("/nope").status_code == 404
