// Supabase connection for the shared MX tracker.
// The publishable key is safe to publish: MX data is only reachable through the passcode-checked
// get_mx / set_mx functions (see supabase_setup.sql).
// While these are placeholders, the MX tracker saves to this browser only (localStorage).
window.BOARD_CONFIG = {
  SUPABASE_URL: "https://ddawupjmiefqobymnyrn.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_fmMt4CSCAQBn6WmBjqudzQ_fMSVAYS1"
};
