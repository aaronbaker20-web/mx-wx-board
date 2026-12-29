// Supabase connection for the shared MX tracker.
// Fill these in from Supabase: Project Settings -> API -> Project URL and anon/public key.
// The anon key is safe to publish: MX data is only reachable through the passcode-checked
// get_mx / set_mx functions (see supabase_setup.sql).
// While these are placeholders, the MX tracker saves to this browser only (localStorage).
window.BOARD_CONFIG = {
  SUPABASE_URL: "YOUR_SUPABASE_URL",
  SUPABASE_ANON_KEY: "YOUR_SUPABASE_ANON_KEY"
};
