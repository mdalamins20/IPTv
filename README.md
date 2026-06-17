# 📺 AloIPTV Premium

<div align="center">
  <img src="https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB" alt="React" />
  <img src="https://img.shields.io/badge/Vite-B73BFE?style=for-the-badge&logo=vite&logoColor=FFD62E" alt="Vite" />
  <img src="https://img.shields.io/badge/Tailwind_CSS-38B2AC?style=for-the-badge&logo=tailwind-css&logoColor=white" alt="Tailwind CSS" />
  <img src="https://img.shields.io/badge/Firebase-FFCA28?style=for-the-badge&logo=firebase&logoColor=black" alt="Firebase" />
</div>

<br />

**AloIPTV Premium** is a state-of-the-art IPTV web application designed to deliver zero-latency streaming and powerful playlist management. Built with modern web technologies, it features an interactive frontend and a highly secure admin panel.

---

## ✨ Key Features

### 🚀 Zero-Latency Streaming
- Powered by `hls.js` with advanced Low-Latency HLS (LL-HLS) configurations.
- Automatic quality switching (Auto, Highest, 1080p, 720p, 480p).
- AbortError handling for rapid, seamless channel switching without buffering.

### 🛡️ Secure Admin Panel
- Access strictly limited to the authorized owner.
- Comprehensive **Dashboard Overview** featuring live visitors and statistics.
- **Advanced Analytics** tracking historical sessions, top visiting countries, and most popular channels.
- Built-in **System Logs Terminal** for monitoring background events, errors, and GitHub Action triggers.

### 📁 Advanced Playlists Manager
- Upload large `.m3u` & `.m3u8` playlists directly to **Firebase Storage** via `uploadBytesResumable` with a beautiful progress bar.
- Automatic channel parsing and accurate channel count display.

### 🤖 Automated Dead Channel Scanner
- Integrated with **GitHub Actions** to periodically scan and clean dead channels.
- Fully controllable and triggerable directly from the Admin Panel.

---

## 🛠️ Technology Stack

- **Frontend:** React.js, Vite, TailwindCSS
- **Icons & UI:** Lucide React
- **Player:** Hls.js
- **Backend & Database:** Firebase Auth, Firestore, Firebase Storage
- **Automation:** GitHub Actions, Node-Fetch

---

## 🚀 Getting Started

### Prerequisites
Make sure you have [Node.js](https://nodejs.org/) installed on your machine.

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/IPTv.git
   cd IPTv
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Configure Environment Variables**
   Create a `.env` file in the root directory and add your Firebase credentials:
   ```env
   VITE_FIREBASE_API_KEY=your_api_key
   VITE_FIREBASE_AUTH_DOMAIN=your_auth_domain
   VITE_FIREBASE_PROJECT_ID=your_project_id
   VITE_FIREBASE_STORAGE_BUCKET=your_storage_bucket
   VITE_FIREBASE_MESSAGING_SENDER_ID=your_messaging_sender_id
   VITE_FIREBASE_APP_ID=your_app_id
   ```

4. **Run the Development Server**
   ```bash
   npm run dev
   ```

---

## 🔐 Admin Configuration
To access the Admin Panel (`/admin`), you must configure the `ALLOWED_UID` in `Admin.jsx` with your specific Firebase User ID.

---

<div align="center">
  <i>Developed with ❤️ for the ultimate IPTV streaming experience.</i>
</div>
