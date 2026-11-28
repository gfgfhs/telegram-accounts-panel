"""Quick verification of storage/db.py"""

import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from app.storage.db import Database
from app.core.paths import DB_FILE


async def main() -> None:
    # Use a temporary DB for the test
    test_db = Path("data/test_accounts.db")
    if test_db.exists():
        test_db.unlink()

    db = Database(test_db)
    await db.connect()

    # Add
    aid = await db.add_account(
        user_id=123456789,
        phone="+79001234567",
        username="test_user",
        name="Test User",
        format="telethon",
        session_path="data/sessions/123456789.session",
        status="unchecked",
    )
    print(f"Added account id={aid}")

    # Get
    acc = await db.get_account(aid)
    assert acc is not None
    assert acc["user_id"] == 123456789
    print(f"Read: {acc['username']} / {acc['phone']}")

    # Duplicate check by user_id
    existing = await db.get_by_user_id(123456789)
    assert existing is not None
    print("Duplicate detection by user_id works")

    # Update
    await db.update_account(aid, status="active", status_reason="OK")
    acc2 = await db.get_account(aid)
    assert acc2["status"] == "active"
    print(f"Updated status: {acc2['status']}")

    # List
    items = await db.list_accounts()
    print(f"List count: {len(items)}")

    # Count
    c = await db.count()
    print(f"Total: {c}")

    await db.close()
    test_db.unlink()
    print("DB test PASSED")


if __name__ == "__main__":
    asyncio.run(main())
