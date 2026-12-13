"""Create persistent local keys without replacing existing settings."""
from pathlib import Path
import secrets
from cryptography.fernet import Fernet

path = Path(__file__).resolve().parent / ".env"
if path.exists():
    print("Existing .env retained. Check its keys and local host settings.")
else:
    path.write_text(
        "DJANGO_SECRET_KEY=" + secrets.token_urlsafe(48) + "\n"
        "FIELD_ENCRYPTION_KEY=" + Fernet.generate_key().decode() + "\n"
        "DJANGO_DEBUG=True\n"
        "DJANGO_ALLOWED_HOSTS=localhost,127.0.0.1,10.0.2.2,[::1]\n",
        encoding="utf-8",
    )
    print("Created .env. Keep it with your database; changing the encryption key loses access to stored codes.")
