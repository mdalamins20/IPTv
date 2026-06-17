import { initializeApp } from 'firebase/app';
import { getFirestore, collection, getDocs, doc, setDoc } from 'firebase/firestore';
import { getAuth, signInWithEmailAndPassword } from 'firebase/auth';
import { getStorage, ref, uploadString } from 'firebase/storage';
import fetch from 'node-fetch';

const firebaseConfig = {
  apiKey: process.env.FIREBASE_API_KEY || "AIzaSyDiwH1Moi4B0U58UJCcAphZdn6sqsArL5k",
  authDomain: process.env.FIREBASE_AUTH_DOMAIN || "iptv-3995c.firebaseapp.com",
  projectId: process.env.FIREBASE_PROJECT_ID || "iptv-3995c",
  storageBucket: process.env.FIREBASE_STORAGE_BUCKET || "iptv-3995c.firebasestorage.app",
  messagingSenderId: process.env.FIREBASE_MESSAGING_SENDER_ID || "197473716446",
  appId: process.env.FIREBASE_APP_ID || "1:197473716446:web:41e99a42eae5967dec5a4f"
};

const app = initializeApp(firebaseConfig);
const db = getFirestore(app);
const auth = getAuth(app);
const storage = getStorage(app);

async function isUrlActive(url) {
  try {
    const response = await fetch(url, { method: 'HEAD', timeout: 5000 });
    return response.ok;
  } catch (error) {
    try {
      const getResponse = await fetch(url, { method: 'GET', timeout: 5000 });
      return getResponse.ok;
    } catch (e) {
      return false;
    }
  }
}

async function processM3UContent(content, filename) {
  const lines = content.split('\n');
  const validLines = ['#EXTM3U']; 
  let i = 1;
  let validCount = 0;
  let totalCount = 0;

  while (i < lines.length) {
    const line = lines[i].trim();
    if (line.startsWith('#EXTINF:')) {
      totalCount++;
      const urlLine = lines[i + 1] ? lines[i + 1].trim() : '';
      
      if (urlLine && !urlLine.startsWith('#')) {
        const isActive = await isUrlActive(urlLine);
        if (isActive) {
          validLines.push(line);
          validLines.push(urlLine);
          validCount++;
        } else {
          console.log(`[${filename}] Dead channel removed: ${urlLine}`);
        }
        i += 2;
      } else {
        i++;
      }
    } else {
      if (line && !line.startsWith('#EXTM3U')) {
        validLines.push(line);
      }
      i++;
    }
  }

  console.log(`[${filename}] Valid channels: ${validCount}/${totalCount}`);
  return validLines.join('\n');
}

async function run() {
  console.log('Starting M3U Scan in Firestore...');
  
  const email = process.env.FIREBASE_ADMIN_EMAIL;
  const password = process.env.FIREBASE_ADMIN_PASSWORD;
  
  if (!email || !password) {
    console.error('Missing FIREBASE_ADMIN_EMAIL or FIREBASE_ADMIN_PASSWORD environment variables.');
    process.exit(1);
  }

  try {
    await signInWithEmailAndPassword(auth, email, password);
    console.log('Successfully authenticated with Firebase.');

    const snapshot = await getDocs(collection(db, 'playlists'));
    
    for (const document of snapshot.docs) {
      const data = document.data();
      let rawContent = data.content;
      
      // If content is in Storage, fetch it via URL
      if (data.url) {
        try {
          const res = await fetch(data.url);
          if (res.ok) rawContent = await res.text();
        } catch (e) {
          console.error(`Failed to fetch ${data.name} from Storage`);
          continue;
        }
      }

      if (!rawContent) continue;

      console.log(`Processing: ${data.name}`);
      const cleanedContent = await processM3UContent(rawContent, data.name);
      
      // If we use storage, update storage instead of Firestore content field
      if (data.storagePath) {
        const storageRef = ref(storage, data.storagePath);
        await uploadString(storageRef, cleanedContent);
        // Update just the timestamp and channel count in Firestore
        await setDoc(doc(db, 'playlists', document.id), {
          ...data,
          channelCount: cleanedContent.match(/#EXTINF/gi)?.length || 0,
          lastScanned: new Date().toISOString()
        }, { merge: true });
      } else {
        // Fallback for legacy text-based playlists
        await setDoc(doc(db, 'playlists', document.id), {
          ...data,
          content: cleanedContent,
          channelCount: cleanedContent.match(/#EXTINF/gi)?.length || 0,
          lastScanned: new Date().toISOString()
        }, { merge: true });
      }
    }
    
    console.log('M3U Scan Complete! Database updated successfully.');
  } catch (error) {
    console.error('Error during scan:', error);
    process.exit(1);
  }
}

run();
