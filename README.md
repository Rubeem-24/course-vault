<div align="center">

# 📚 CourseVault

**Your whole degree, organised in one place.**

Store coursework by semester and course, open it in the browser and share folders with classmates.

[![Live Demo](https://img.shields.io/badge/Live-Demo-5b5cf0?style=for-the-badge)](https://rubeem-24.github.io/course-vault/)

![HTML5](https://img.shields.io/badge/HTML5-E34F26?logo=html5&logoColor=white)
![CSS3](https://img.shields.io/badge/CSS3-1572B6?logo=css3&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-F7DF1E?logo=javascript&logoColor=black)
![Supabase](https://img.shields.io/badge/Supabase-3FCF8E?logo=supabase&logoColor=white)
![Backblaze B2](https://img.shields.io/badge/Backblaze_B2-E21E29?logo=backblaze&logoColor=white)

</div>

---

## 💡 Why I built it
Course material ends up scattered across chats, downloads and drives. CourseVault keeps it in one structure you design yourself: semester → course → midterm, final, quizzes and assignments.

## ✨ Features

| Feature | What it does |
|---|---|
| 🗂️ **Nested folders** | Create your own semester and course structure |
| 👀 **In-browser preview** | PDFs, images, video, audio, code and Office files |
| 🔗 **Saved links** | Keep Drive or YouTube links beside your files |
| 🤝 **Folder sharing** | Invite by email; friends accept or reject, with view and download access |
| ⏰ **Reminders** | Upcoming tasks, with WhatsApp messages and calendar export |
| 🎨 **Themes** | Pick your own colour, with automatic dark mode |
| 📊 **Storage bar** | See how much space you have used |

## 🏗️ Architecture

```mermaid
flowchart LR
    U[Browser app<br/>GitHub Pages] -->|login, folders, sharing| S[(Supabase<br/>Auth + Postgres)]
    U -->|request a file link| F[Edge Function]
    F -->|check access| S
    F -->|temporary signed URL| U
    U -->|upload / download| B[(Backblaze B2<br/>private bucket)]
```

## 🔒 Security
- Row Level Security keeps each user's data private.
- The storage bucket is private; files are reached through short-lived signed links.
- Secret keys stay in Supabase secrets, never in the repository.
- Shared folders expose only that folder and its contents.

## 📁 Project structure
```text
├── index.html                  # the web app
├── supabase/
│   ├── setup.sql               # base tables and storage rules
│   ├── sharing.sql             # folder invitations
│   ├── b2.sql                  # file records and usage
│   └── functions/files/index.ts
└── scripts/b2_setup.py         # bucket CORS and cleanup rules
```

## 🚀 Run your own copy
1. Run `setup.sql`, `sharing.sql` and `b2.sql` in the Supabase SQL Editor, in that order.
2. Keep email confirmation on and set your site address in Authentication → URL Configuration.
3. Create a private B2 bucket, then add `B2_KEY_ID` and `B2_APP_KEY` as Supabase secrets.
4. Put your bucket details in `index.ts` and `b2_setup.py`.
5. Deploy the function as `files` with legacy JWT verification off.
6. Run `python scripts/b2_setup.py`.
7. Add your Supabase URL and publishable key to `index.html`, then enable GitHub Pages.

## ⚠️ Limitations
- WhatsApp reminders open a ready-written message; you press send.
- Shared folders are read-only.
- Free storage is 10 GB, shared by all users.
- Office previews use Microsoft's online viewer.

## 🗺️ Ideas for later
- [ ] Automatic reminders
- [ ] Password reset
- [ ] Search across folders
- [ ] Editing rights for shared folders

## 👤 Author
**Rubeem Afzal** · COMSATS University Islamabad, Lahore Campus · [GitHub](https://github.com/Rubeem-24)
