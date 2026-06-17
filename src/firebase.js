import { initializeApp } from "firebase/app";
import { getFirestore } from "firebase/firestore";
import { getStorage } from "firebase/storage";
import { getAuth } from "firebase/auth";

const firebaseConfig = {
  apiKey: "AIzaSyDiwH1Moi4B0U58UJCcAphZdn6sqsArL5k",
  authDomain: "iptv-3995c.firebaseapp.com",
  projectId: "iptv-3995c",
  storageBucket: "iptv-3995c.firebasestorage.app",
  messagingSenderId: "197473716446",
  appId: "1:197473716446:web:41e99a42eae5967dec5a4f",
  measurementId: "G-9X4GC6FRHD"
};

// Initialize Firebase
const app = initializeApp(firebaseConfig);

// Initialize Firebase services
export const db = getFirestore(app);
export const storage = getStorage(app);
export const auth = getAuth(app);
export default app;
