NESTMATE - SOURCE CODE

frontend/  Runs in the browser. Open index.html, or upload the folder to any web host.
  index.html                  Page structure
  css/style.css               Design
  js/backend-connection.js    Sign-in, email codes, demo accounts, saving to and loading from the database
  js/app.js                   Map, listings, student, owner and admin screens, comments, moderation

backend/   Runs on Supabase (PostgreSQL database, authentication and file storage).
  1-setup.sql                 Tables, sign-up trigger, roles, access rules, change log, sample data
  2-comments.sql              Automatic flagging, photo and video storage, stricter access rules
  3-otp-email-template.html   Email that carries the sign-in code (Authentication > Emails > Magic link or OTP)

To set up a new copy: create a Supabase project, run the two SQL files in order in the SQL
Editor, set up SMTP and the email template, then put your project URL and publishable key at
the top of js/backend-connection.js. To make an admin, sign up on the site, then run:
  update public.profiles set role='admin' where email='you@example.com';
