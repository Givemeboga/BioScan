import os
import sys

from database import engine
from sqlalchemy import text
from passlib.context import CryptContext

pwd_context = CryptContext(
    schemes=["pbkdf2_sha256"],
    deprecated="auto"
)

# Prevent accidental execution in production
if os.getenv("ENVIRONMENT", "development").lower() == "production":
    sys.exit("ERROR: This test script cannot run in production.")

if os.getenv("BIOSCAN_ALLOW_TEST_PASSWORD_RESET") != "1":
    sys.exit("ERROR: Test password reset is not authorized.")

new_password = os.getenv("BIOSCAN_TEST_PASSWORD")
email = os.getenv("BIOSCAN_TEST_EMAIL")

if not new_password or not email:
    sys.exit("ERROR: Required environment variables are missing.")

new_pwd = pwd_context.hash(new_password)

with engine.connect() as conn:
    result = conn.execute(
        text("""
            UPDATE bioscan.utilisateur
            SET mot_de_passe = :pwd
            WHERE email = :email
        """),
        {"pwd": new_pwd, "email": email}
    )
    conn.commit()

    print(f"Updated {result.rowcount} user(s).")