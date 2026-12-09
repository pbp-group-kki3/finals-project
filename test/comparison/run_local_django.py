"""Run the Flutter HTTP smoke test against an isolated Django test database."""
import os
from pathlib import Path
import secrets
import subprocess
import sys
from unittest.mock import patch

flutter_root = Path(__file__).resolve().parents[2]
django_root = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(django_root))
os.environ.update(DJANGO_SETTINGS_MODULE="midterm_project.settings", DATABASE_URL="", PRODUCTION="False")

import django
django.setup()
from django.contrib.auth import get_user_model
from django.test import LiveServerTestCase
from django.test.runner import DiscoverRunner


class ComparisonLiveTest(LiveServerTestCase):
    def test_flutter_client(self):
        password = secrets.token_urlsafe(24)
        get_user_model().objects.create_user(username="comparison-test", password=password)
        products = {
            "001": {"code": "001", "product_name": "Milk", "quantity": "250 ml", "ecoscore_grade": "a-plus",
                    "nutriments": {"sugars_100g": 2}},
            "002": {"code": "002", "product_name": "Oat drink", "quantity": "250 ml", "ecoscore_grade": "f",
                    "nutriments": {"sugars_100g": 5}},
        }
        with (patch("comparison.services.get_product", side_effect=products.get),
              patch("main.api_views.browse_products", return_value=list(products.values()))):
            subprocess.run(
                ["flutter", "test", "--no-pub", "--reporter", "expanded",
                 "test/comparison/local_django_test.dart"],
                cwd=flutter_root, check=True, env={
                    **os.environ, "COMPARISON_TEST_SERVER": self.live_server_url,
                    "COMPARISON_TEST_PASSWORD": password,
                },
            )


if __name__ == "__main__":
    sys.exit(bool(DiscoverRunner().run_tests(["__main__.ComparisonLiveTest"])))
