import { createClient } from '@supabase/supabase-js';

const url = 'https://ydhiucquypdzkneghlku.supabase.co'; // ganti SB_URL
const anon = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlkaGl1Y3F1eXBkemtuZWdobGt1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTQ4ODIwNTIsImV4cCI6MjA3MDQ1ODA1Mn0.WvwEN2SJ7zISWdf14eRZvjLKzkOg1kfg8BlZJfd6Sic'; // ganti SB_ANON_KEY dari Supabase project settings
const email = 'staff@test.local';
const password = 'Test12345';

const supa = createClient(url, anon);

const { data, error } = await supa.auth.signInWithPassword({
  email,
  password
});

if (error) {
  console.error('Login error:', error);
  process.exit(1);
}

console.log('JWT Access Token:\n', data.session.access_token);
