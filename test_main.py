import os
import tempfile
import unittest
from unittest.mock import patch
import httpx
from fastapi.testclient import TestClient
from main import app


class Demo(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.enterContext(patch.dict(os.environ, STUDENT_DB=directory.name + "/test.db"))
        self.client = self.enterContext(TestClient(app))
        self.data = dict(name="Kavi", department="CS AI", year=2)

    def test_crud(self):
        c = self.client
        self.assertEqual(c.post("/students", json=self.data).status_code, 201)
        self.assertEqual(c.get("/students/1").json()["name"], "Kavi")
        self.assertEqual(c.put("/students/1", json=dict(self.data, year=3)).json()["year"], 3)
        self.assertEqual(c.get("/students").json()[0]["year"], 3)
        self.assertEqual(c.delete("/students/1").status_code, 200)
        self.assertEqual(c.get("/students/1").status_code, 404)

    def test_validation(self):
        self.assertEqual(self.client.post("/students", json=dict(self.data, name=" ")).status_code, 422)

    @patch("main.httpx.post")
    def test_bot(self, post):
        self.client.post("/students", json=self.data)
        post.return_value.json.return_value = {"message": {"content": "Kavi"}}
        body = {"query": "Who is in year 2?"}
        self.assertEqual(self.client.post("/bot", json=body).json()["answer"], "Kavi")
        self.assertIn("Kavi", post.call_args.kwargs["json"]["messages"][1]["content"])
        post.side_effect = httpx.ConnectError("offline")
        self.assertEqual(self.client.post("/bot", json=body).status_code, 503)

    @patch("main.httpx.post")
    def test_history(self, post):
        body = {"query": "How many students are registered?"}
        post.return_value.json.return_value = {"message": {"content": "Zero"}}
        self.assertEqual(self.client.post("/ai/ask", json=body).json(), {"answer": "Zero"})
        post.side_effect = httpx.ConnectError("offline")
        self.assertEqual(self.client.post("/ai/ask", json=body).status_code, 503)
        rows = self.client.get("/ai/history").json()
        self.assertEqual(len(rows), 1)
        self.assertEqual((rows[0]["question"], rows[0]["answer"]), (body["query"], "Zero"))
