#!/usr/bin/env python3
"""Static safety checks for the Phase 1 Supabase migration."""
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
SQL = (ROOT / "supabase/migrations/202611290001_phase1_social_messaging.sql").read_text(encoding="utf-8")
PHASE2 = (ROOT / "supabase/migrations/202612010001_message_receipts_typing.sql").read_text(encoding="utf-8")


class MigrationSafetyTests(unittest.TestCase):
    def test_dollar_quotes_are_balanced(self):
        self.assertEqual(SQL.count("$$") % 2, 0)
        self.assertNotRegex(SQL, r"(?m)\bas\s+\$(?!\$)")

    def test_all_user_tables_enable_rls(self):
        for table in ("profiles", "friend_requests", "user_blocks", "conversations", "conversation_members", "messages"):
            with self.subTest(table=table):
                self.assertRegex(SQL, rf"(?is)alter\s+table\s+public\.{table}\s+enable\s+row\s+level\s+security")

    def test_friend_requests_start_pending_and_cannot_be_directly_updated(self):
        self.assertRegex(SQL, r"(?is)create\s+policy\s+\"users send own friend requests\".*?status\s*=\s*'pending'")
        self.assertIn("revoke update on public.friend_requests from authenticated;", SQL)

    def test_reversed_friend_request_pairs_are_unique(self):
        self.assertIn("least(sender_id, receiver_id)", SQL)
        self.assertIn("greatest(sender_id, receiver_id)", SQL)

    def test_direct_conversation_requires_accepted_friendship(self):
        self.assertIn("f.status = 'accepted'", SQL)

    def test_message_writes_require_membership_and_respect_blocks(self):
        self.assertIn("public.is_conversation_member(conversation_id)", SQL)
        self.assertIn("public.is_blocked_between((select auth.uid()), peer.user_id)", SQL)
        self.assertIn("revoke update on public.messages from authenticated;", SQL)

    def test_media_bucket_is_private(self):
        self.assertRegex(SQL, r"(?is)values\s*\('chat-media',\s*'chat-media',\s*false")
        self.assertIn("storage.foldername(name)", SQL)

    def test_security_definer_functions_pin_search_path(self):
        for function in ("handle_new_user", "respond_to_friend_request", "create_direct_conversation"):
            with self.subTest(function=function):
                pos = SQL.index(f"function public.{function}")
                self.assertIn("security definer set search_path = ''", SQL[pos:pos + 350])


class MessagingPresenceMigrationTests(unittest.TestCase):
    def test_dollar_quotes_are_balanced(self):
        self.assertEqual(PHASE2.count("$") % 2, 0)
        self.assertNotRegex(PHASE2, r"(?m)\\bas\\s+\\$(?!\\$)")

    def test_receipts_have_rls_and_read_only_client_access(self):
        self.assertIn("alter table public.message_receipts enable row level security;", PHASE2)
        self.assertIn("grant select on public.message_receipts to authenticated;", PHASE2)
        self.assertIn("revoke all on public.message_receipts from anon, authenticated;", PHASE2)

    def test_receipt_rpc_rejects_sender_and_invalid_status(self):
        self.assertIn("receipt_status not in ('delivered', 'read')", PHASE2)
        self.assertIn("message_row.sender_id = caller", PHASE2)
        self.assertIn("public.is_conversation_member(message_row.conversation_id)", PHASE2)

    def test_receipt_status_is_monotonic(self):
        self.assertRegex(PHASE2, r"(?is)when public\\.message_receipts\\.status = 'read' then 'read'.*?when excluded\\.status = 'read' then 'read'")

    def test_typing_state_is_member_scoped_and_expires(self):
        self.assertIn("alter table public.conversation_typing enable row level security;", PHASE2)
        self.assertIn("public.is_conversation_member(conversation_id)", PHASE2)
        self.assertIn("now() + interval '8 seconds'", PHASE2)
        self.assertIn("where expires_at <= now()", PHASE2)

    def test_typing_and_receipt_writes_use_authenticated_rpcs(self):
        self.assertIn("grant execute on function public.set_message_receipt(uuid, text) to authenticated;", PHASE2)
        self.assertIn("grant execute on function public.set_conversation_typing(uuid, boolean) to authenticated;", PHASE2)
        self.assertIn("revoke all on public.conversation_typing from anon, authenticated;", PHASE2)


if __name__ == "__main__":
    unittest.main(verbosity=2)
