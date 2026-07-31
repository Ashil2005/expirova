import asyncio
import unittest

import httpx

from app.main import app


class MockApiContractTest(unittest.TestCase):
    """Exercises mobile and station contract shapes against the runnable mock."""

    def request(self, method: str, path: str, **kwargs: object) -> httpx.Response:
        """Runs one in-process ASGI request without depending on a development server."""

        return asyncio.run(self._request(method, path, **kwargs))

    async def _request(self, method: str, path: str, **kwargs: object) -> httpx.Response:
        transport = httpx.ASGITransport(app=app)
        async with httpx.AsyncClient(
            transport=transport,
            base_url="http://mockserver",
        ) as client:
            return await client.request(method, path, **kwargs)

    def test_recognition_returns_fused_ocr_fixture(self) -> None:
        """Verifies Flutter's five-frame request receives raw text and confidence."""

        response = self.request(
            "POST",
            "/v1/recognition/expiry",
            json={
                "barcode": "8901234567890",
                "frames": [
                    {"id": f"frame-{index}", "jpeg_base64": "YWJjZA=="}
                    for index in range(5)
                ],
            },
        )

        self.assertEqual(response.status_code, 200)
        self.assertIn("EXP", response.json()["raw_text"])
        self.assertGreater(response.json()["confidence"], 0.8)

    def test_station_jpeg_post_appears_in_snapshot(self) -> None:
        """Verifies a firmware JPEG post becomes visible to mobile station polling."""

        receipt = self.request(
            "POST",
            "/v1/stations/lab-1/frames",
            content=b"mock-jpeg",
            headers={
                "Content-Type": "image/jpeg",
                "X-Capture-Id": "capture-1",
                "X-Barcode": "8901234567890",
            },
        )
        snapshot = self.request("GET", "/v1/stations/lab-1/snapshot")

        self.assertEqual(receipt.status_code, 202)
        self.assertEqual(snapshot.status_code, 200)
        self.assertTrue(
            any(result["id"] == "result-capture-1" for result in snapshot.json()["results"])
        )


if __name__ == "__main__":
    unittest.main()
