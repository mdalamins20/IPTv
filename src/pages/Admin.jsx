import React, { useState, useEffect, useCallback } from 'react';
import { auth, db, storage } from '../firebase';
import { signInWithEmailAndPassword, onAuthStateChanged, signOut } from 'firebase/auth';
import { doc, getDoc, setDoc, collection, addDoc, getDocs, deleteDoc, query, onSnapshot, orderBy, limit } from 'firebase/firestore';
import { ref, uploadBytesResumable, getDownloadURL, deleteObject } from 'firebase/storage';
import { Save, Upload, Trash2, LogOut, Settings, List, Plus, X, Image as ImageIcon, Activity, Users, PlaySquare, Shield, RefreshCw, Tv, LayoutDashboard, Menu, BarChart3, TerminalSquare, AlertCircle } from 'lucide-react';
import Cropper from 'react-easy-crop';
import { getCroppedImg } from '../utils/cropImage';

// Helper to log system events
const logSystemEvent = async (message, type = 'info') => {
  try {
    await addDoc(collection(db, 'system_logs'), {
      message,
      type,
      timestamp: new Date().toISOString()
    });
  } catch (e) {
    console.error('Failed to write log', e);
  }
};

export default function Admin() {
  const [user, setUser] = useState(null);
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  
  // Navigation State
  const [activeTab, setActiveTab] = useState('dashboard'); // 'dashboard', 'analytics', 'playlists', 'logs', 'settings'
  const [isSidebarOpen, setIsSidebarOpen] = useState(false);
  
  // Data State
  const [settings, setSettings] = useState({ title: '', logoUrl: '', headerImage: '', themeColor: '#09090b', githubPat: '', githubRepo: '' });
  const [playlists, setPlaylists] = useState([]);
  const [uploading, setUploading] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [visitors, setVisitors] = useState([]);
  const [totalChannels, setTotalChannels] = useState(0);
  const [systemLogs, setSystemLogs] = useState([]);
  const [analyticsEvents, setAnalyticsEvents] = useState([]);
  
  // Cropper state
  const [imageSrc, setImageSrc] = useState(null);
  const [crop, setCrop] = useState({ x: 0, y: 0 });
  const [zoom, setZoom] = useState(1);
  const [croppedAreaPixels, setCroppedAreaPixels] = useState(null);
  const [aspectRatio, setAspectRatio] = useState(1);
  const [cropTarget, setCropTarget] = useState(null); 
  
  const ALLOWED_UID = 'Md9zeJuDasWaHs0DG572rbdZIEe2';

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (u) => {
      if (u) {
        if (u.uid === ALLOWED_UID) {
          setUser(u);
          fetchSettings();
          fetchPlaylists();
          listenVisitors();
          listenLogs();
          fetchAnalytics();
        } else {
          await signOut(auth);
          setUser(null);
          alert('Access Denied: You are not authorized to access the Admin Panel.');
        }
      } else {
        setUser(null);
      }
    });
    return () => unsub();
  }, []);

  const listenVisitors = () => {
    const q = query(collection(db, 'visitors'));
    return onSnapshot(q, (snapshot) => {
      const activeVisitors = [];
      const now = new Date().getTime();
      snapshot.forEach(doc => {
        const data = doc.data();
        const lastActiveTime = new Date(data.lastActive).getTime();
        if (now - lastActiveTime < 15 * 60 * 1000) {
          activeVisitors.push({ id: doc.id, ...data });
        }
      });
      setVisitors(activeVisitors);
    });
  };

  const listenLogs = () => {
    const q = query(collection(db, 'system_logs'), orderBy('timestamp', 'desc'), limit(100));
    return onSnapshot(q, (snapshot) => {
      const logs = [];
      snapshot.forEach(doc => logs.push({ id: doc.id, ...doc.data() }));
      setSystemLogs(logs);
    });
  };

  const fetchAnalytics = async () => {
    const q = query(collection(db, 'analytics_events'), orderBy('timestamp', 'desc'));
    const snapshot = await getDocs(q);
    const events = [];
    snapshot.forEach(doc => events.push({ id: doc.id, ...doc.data() }));
    setAnalyticsEvents(events);
  };

  const handleLogin = async (e) => {
    e.preventDefault();
    try {
      const userCredential = await signInWithEmailAndPassword(auth, email, password);
      if (userCredential.user.uid !== ALLOWED_UID) {
        await signOut(auth);
        throw new Error('Unauthorized Account');
      }
      logSystemEvent('Admin logged in successfully', 'success');
    } catch (err) {
      logSystemEvent('Failed login attempt', 'error');
      alert("Login failed: " + err.message);
    }
  };

  const fetchSettings = async () => {
    const d = await getDoc(doc(db, 'settings', 'general'));
    if (d.exists()) {
      setSettings((prev) => ({ ...prev, ...d.data() }));
    }
  };

  const saveSettings = async () => {
    try {
      await setDoc(doc(db, 'settings', 'general'), settings);
      logSystemEvent('Site settings updated', 'info');
      alert('Settings saved!');
    } catch (e) {
      logSystemEvent('Failed to save settings: ' + e.message, 'error');
      alert('Failed to save settings: ' + e.message);
    }
  };

  const fetchPlaylists = async () => {
    const snapshot = await getDocs(collection(db, 'playlists'));
    const list = [];
    let channelsCount = 0;
    snapshot.forEach(doc => {
      const data = doc.data();
      list.push({ id: doc.id, ...data });
      if (data.channelCount) channelsCount += data.channelCount;
    });
    setPlaylists(list);
    setTotalChannels(channelsCount);
  };

  const triggerGitHubAction = async () => {
    if (!settings.githubPat || !settings.githubRepo) {
      alert("Please configure your GitHub PAT and Repo Name in Settings first.");
      setActiveTab('settings');
      return;
    }
    try {
      logSystemEvent('Triggering GitHub Action scan...', 'info');
      const res = await fetch(`https://api.github.com/repos/${settings.githubRepo}/dispatches`, {
        method: 'POST',
        headers: {
          'Accept': 'application/vnd.github.v3+json',
          'Authorization': `token ${settings.githubPat}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ event_type: 'm3u_scan' })
      });
      if(res.ok) {
        logSystemEvent('GitHub Action scan started successfully', 'success');
        alert("Scan started! It will run in the background and clean dead channels.");
      } else {
        const errorText = await res.text();
        logSystemEvent(`GitHub Action scan failed: ${errorText}`, 'error');
        alert("Failed to start scan: " + errorText);
      }
    } catch (err) {
      logSystemEvent(`GitHub Action trigger error: ${err.message}`, 'error');
      alert("Error triggering GitHub Action: " + err.message);
    }
  };

  const handlePlaylistUpload = async (e) => {
    const files = Array.from(e.target.files);
    if (!files.length) return;
    
    setUploading(true);
    setUploadProgress(0);
    try {
      for (let i = 0; i < files.length; i++) {
        const file = files[i];
        logSystemEvent(`Started uploading playlist: ${file.name}`, 'info');
        
        // Read file to get channel count
        const text = await file.text();
        const channelCount = text.match(/#EXTINF/gi)?.length || 0;
        
        const storageRef = ref(storage, `playlists/${Date.now()}_${file.name}`);
        const uploadTask = uploadBytesResumable(storageRef, file);

        await new Promise((resolve, reject) => {
          uploadTask.on('state_changed', 
            (snapshot) => {
              const progress = (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
              setUploadProgress(progress);
            }, 
            (error) => {
              reject(error);
            }, 
            async () => {
              const url = await getDownloadURL(uploadTask.snapshot.ref);
              // Save metadata to Firestore
              await addDoc(collection(db, 'playlists'), {
                name: file.name,
                url: url,
                channelCount: channelCount,
                storagePath: storageRef.fullPath,
                createdAt: new Date().toISOString()
              });
              logSystemEvent(`Playlist uploaded successfully: ${file.name} (${channelCount} channels)`, 'success');
              resolve();
            }
          );
        });
      }
      
      fetchPlaylists();
      alert('Playlists uploaded successfully!');
      
      if (confirm("Do you want to run the scanner to remove dead channels from the new files now?")) {
        triggerGitHubAction();
      }
    } catch (err) {
      logSystemEvent(`Playlist upload failed: ${err.message}`, 'error');
      alert('Upload failed: ' + err.message);
    } finally {
      setUploading(false);
      setUploadProgress(0);
    }
    e.target.value = ''; 
  };

  const deletePlaylist = async (playlist) => {
    if (!confirm(`Are you sure you want to delete ${playlist.name}?`)) return;
    try {
      if (playlist.storagePath) {
        const storageRef = ref(storage, playlist.storagePath);
        await deleteObject(storageRef).catch(console.error); // Ignore if already deleted
      }
      await deleteDoc(doc(db, 'playlists', playlist.id));
      logSystemEvent(`Deleted playlist: ${playlist.name}`, 'info');
      fetchPlaylists();
    } catch (err) {
      logSystemEvent(`Delete playlist failed: ${err.message}`, 'error');
      alert('Delete failed: ' + err.message);
    }
  };

  // Image Cropping Logic
  const onCropComplete = useCallback((croppedArea, croppedAreaPixels) => {
    setCroppedAreaPixels(croppedAreaPixels);
  }, []);

  const handleImageSelect = async (e, targetField) => {
    if (e.target.files && e.target.files.length > 0) {
      const file = e.target.files[0];
      let imageDataUrl = await readFile(file);
      setImageSrc(imageDataUrl);
      setCropTarget(targetField);
      setAspectRatio(targetField === 'logoUrl' ? 1 : 16 / 4); 
    }
    e.target.value = ''; 
  };

  const readFile = (file) => {
    return new Promise((resolve) => {
      const reader = new FileReader();
      reader.addEventListener('load', () => resolve(reader.result), false);
      reader.readAsDataURL(file);
    });
  };

  const saveCroppedImage = async () => {
    try {
      const croppedImageBase64 = await getCroppedImg(imageSrc, croppedAreaPixels);
      setSettings(prev => ({ ...prev, [cropTarget]: croppedImageBase64 }));
      setImageSrc(null); 
      setCropTarget(null);
    } catch (e) {
      console.error(e);
      alert('Error cropping image');
    }
  };

  // Derived Analytics Data
  const topCountries = Object.entries(analyticsEvents.reduce((acc, ev) => {
    acc[ev.country] = (acc[ev.country] || 0) + 1;
    return acc;
  }, {})).sort((a, b) => b[1] - a[1]).slice(0, 5);

  const topChannels = Object.entries(analyticsEvents.reduce((acc, ev) => {
    if (ev.currentChannel && ev.currentChannel !== 'Browsing Homepage') {
      acc[ev.currentChannel] = (acc[ev.currentChannel] || 0) + 1;
    }
    return acc;
  }, {})).sort((a, b) => b[1] - a[1]).slice(0, 5);

  if (!user) {
    return (
      <div className="min-h-screen bg-black flex items-center justify-center p-4 relative overflow-hidden">
        <div className="absolute top-1/4 left-1/4 w-96 h-96 bg-primary/20 rounded-full blur-[128px]"></div>
        <div className="absolute bottom-1/4 right-1/4 w-96 h-96 bg-accent/20 rounded-full blur-[128px]"></div>

        <form onSubmit={handleLogin} className="relative bg-zinc-900/60 backdrop-blur-xl p-8 rounded-2xl shadow-2xl w-full max-w-md border border-white/10 z-10">
          <div className="flex justify-center mb-6">
            <div className="w-16 h-16 bg-primary/20 rounded-full flex items-center justify-center border border-primary/50 shadow-[0_0_15px_rgba(var(--primary-rgb),0.5)]">
              <Shield className="text-primary" size={32} />
            </div>
          </div>
          <h2 className="text-2xl font-bold text-white mb-8 text-center tracking-wide">Admin Portal</h2>
          <div className="space-y-4">
            <input 
              type="email" placeholder="Email" required
              value={email} onChange={e => setEmail(e.target.value)}
              className="w-full bg-black/50 text-white p-3.5 rounded-xl border border-white/10 focus:border-primary focus:ring-1 focus:ring-primary outline-none transition-all placeholder-zinc-500"
            />
            <input 
              type="password" placeholder="Password" required
              value={password} onChange={e => setPassword(e.target.value)}
              className="w-full bg-black/50 text-white p-3.5 rounded-xl border border-white/10 focus:border-primary focus:ring-1 focus:ring-primary outline-none transition-all placeholder-zinc-500"
            />
          </div>
          <button type="submit" className="w-full bg-gradient-to-r from-primary to-accent text-white font-bold py-3.5 rounded-xl mt-8 hover:opacity-90 transition-opacity shadow-lg">
            Login Securely
          </button>
        </form>
      </div>
    );
  }

  // Define tab navigation items
  const navItems = [
    { id: 'dashboard', label: 'Dashboard Overview', icon: LayoutDashboard },
    { id: 'analytics', label: 'Advanced Analytics', icon: BarChart3 },
    { id: 'playlists', label: 'Playlists Manager', icon: List },
    { id: 'logs', label: 'System Logs', icon: TerminalSquare },
    { id: 'settings', label: 'Site Settings', icon: Settings }
  ];

  return (
    <div className="min-h-screen bg-black text-gray-200 font-sans flex relative overflow-hidden">
      {/* Background blobs */}
      <div className="absolute top-0 right-0 w-full h-full pointer-events-none z-0 overflow-hidden">
        <div className="absolute -top-40 -right-40 w-96 h-96 bg-primary/10 rounded-full blur-[100px]"></div>
        <div className="absolute bottom-0 left-0 w-[500px] h-[500px] bg-accent/5 rounded-full blur-[150px]"></div>
      </div>

      {/* Mobile Sidebar Overlay */}
      {isSidebarOpen && (
        <div className="fixed inset-0 bg-black/80 z-40 lg:hidden" onClick={() => setIsSidebarOpen(false)}></div>
      )}

      {/* Sidebar */}
      <aside className={`fixed lg:static top-0 left-0 h-full w-64 bg-zinc-950/80 backdrop-blur-2xl border-r border-white/5 flex flex-col z-50 transition-transform duration-300 ease-in-out ${isSidebarOpen ? 'translate-x-0' : '-translate-x-full lg:translate-x-0'}`}>
        <div className="p-6 border-b border-white/5 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="p-2 bg-gradient-to-br from-primary to-accent rounded-lg">
              <Shield className="text-white" size={20} />
            </div>
            <h1 className="text-xl font-bold text-white tracking-tight">Admin</h1>
          </div>
          <button className="lg:hidden text-zinc-400 hover:text-white" onClick={() => setIsSidebarOpen(false)}>
            <X size={20} />
          </button>
        </div>

        <nav className="flex-1 p-4 space-y-2">
          {navItems.map((item) => (
            <button
              key={item.id}
              onClick={() => { setActiveTab(item.id); setIsSidebarOpen(false); }}
              className={`w-full flex items-center gap-3 px-4 py-3 rounded-xl transition-all font-medium text-sm ${
                activeTab === item.id 
                  ? 'bg-primary/20 text-primary border border-primary/20 shadow-[0_0_15px_rgba(var(--primary-rgb),0.1)]' 
                  : 'text-zinc-400 hover:bg-white/5 hover:text-white'
              }`}
            >
              <item.icon size={18} />
              {item.label}
            </button>
          ))}
        </nav>

        <div className="p-4 border-t border-white/5">
          <button onClick={() => signOut(auth)} className="w-full flex items-center gap-3 px-4 py-3 rounded-xl text-red-400 hover:bg-red-500/10 hover:text-red-300 transition-all font-medium text-sm">
            <LogOut size={18} /> Logout Session
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <main className="flex-1 h-screen overflow-y-auto relative z-10 flex flex-col">
        {/* Mobile Header */}
        <header className="lg:hidden flex items-center justify-between p-4 bg-zinc-950/80 backdrop-blur-xl border-b border-white/5 sticky top-0 z-30">
          <button onClick={() => setIsSidebarOpen(true)} className="p-2 text-zinc-400 hover:text-white bg-white/5 rounded-lg">
            <Menu size={20} />
          </button>
          <h2 className="text-lg font-bold text-white capitalize">{activeTab}</h2>
          <div className="w-9 h-9 bg-primary/20 rounded-full border border-primary/30 flex items-center justify-center">
            <Shield className="text-primary" size={16} />
          </div>
        </header>

        <div className="p-6 md:p-10 max-w-6xl mx-auto w-full space-y-8 pb-20">
          
          {/* TAB: DASHBOARD */}
          {activeTab === 'dashboard' && (
            <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
              <header className="mb-8 hidden lg:block">
                <h2 className="text-3xl font-bold text-white tracking-tight">Dashboard Overview</h2>
                <p className="text-zinc-400 mt-1">Real-time statistics and visitor tracking.</p>
              </header>

              {/* Stats Cards */}
              <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg relative overflow-hidden group">
                  <div className="absolute top-0 right-0 p-4 opacity-10 group-hover:opacity-20 transition-opacity">
                    <Users size={80} className="text-blue-500 -mt-4 -mr-4" />
                  </div>
                  <div className="flex items-center gap-4 relative z-10">
                    <div className="p-4 bg-blue-500/20 rounded-xl border border-blue-500/30">
                      <Users className="text-blue-400" size={24} />
                    </div>
                    <div>
                      <p className="text-sm text-zinc-400 font-medium uppercase tracking-wider">Active Visitors</p>
                      <h3 className="text-3xl font-bold text-white mt-1">{visitors.length}</h3>
                    </div>
                  </div>
                </div>
                
                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg relative overflow-hidden group">
                  <div className="absolute top-0 right-0 p-4 opacity-10 group-hover:opacity-20 transition-opacity">
                    <PlaySquare size={80} className="text-purple-500 -mt-4 -mr-4" />
                  </div>
                  <div className="flex items-center gap-4 relative z-10">
                    <div className="p-4 bg-purple-500/20 rounded-xl border border-purple-500/30">
                      <PlaySquare className="text-purple-400" size={24} />
                    </div>
                    <div>
                      <p className="text-sm text-zinc-400 font-medium uppercase tracking-wider">Total Playlists</p>
                      <h3 className="text-3xl font-bold text-white mt-1">{playlists.length}</h3>
                    </div>
                  </div>
                </div>

                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg relative overflow-hidden group">
                  <div className="absolute top-0 right-0 p-4 opacity-10 group-hover:opacity-20 transition-opacity">
                    <Tv size={80} className="text-green-500 -mt-4 -mr-4" />
                  </div>
                  <div className="flex items-center gap-4 relative z-10">
                    <div className="p-4 bg-green-500/20 rounded-xl border border-green-500/30">
                      <Tv className="text-green-400" size={24} />
                    </div>
                    <div>
                      <p className="text-sm text-zinc-400 font-medium uppercase tracking-wider">Total Channels</p>
                      <h3 className="text-3xl font-bold text-white mt-1">{totalChannels.toLocaleString()}</h3>
                    </div>
                  </div>
                </div>
              </div>

              {/* Live Visitors Table */}
              <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg">
                <div className="flex items-center justify-between mb-6">
                  <h3 className="text-xl font-bold text-white flex items-center gap-2">
                    <Activity className="text-primary"/> Live Activity Stream
                  </h3>
                  <span className="flex h-3 w-3 relative">
                    <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-green-400 opacity-75"></span>
                    <span className="relative inline-flex rounded-full h-3 w-3 bg-green-500"></span>
                  </span>
                </div>
                
                <div className="overflow-x-auto custom-scrollbar border border-white/5 rounded-xl">
                  <table className="w-full text-left text-sm text-zinc-400 whitespace-nowrap">
                    <thead className="text-xs uppercase bg-black/40 text-zinc-300">
                      <tr>
                        <th className="px-6 py-4 rounded-tl-xl font-semibold tracking-wider">Visitor IP</th>
                        <th className="px-6 py-4 font-semibold tracking-wider">Location</th>
                        <th className="px-6 py-4 font-semibold tracking-wider">ISP / Org</th>
                        <th className="px-6 py-4 rounded-tr-xl font-semibold tracking-wider">Currently Watching</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-white/5">
                      {visitors.length === 0 ? (
                        <tr><td colSpan="4" className="text-center py-12 text-zinc-500">No active visitors right now. Waiting for traffic...</td></tr>
                      ) : (
                        visitors.map(v => (
                          <tr key={v.id} className="bg-zinc-900/20 hover:bg-white/5 transition-colors">
                            <td className="px-6 py-4 font-medium text-white">{v.ip}</td>
                            <td className="px-6 py-4">
                              <div className="flex items-center gap-2">
                                <span className="w-2 h-2 rounded-full bg-blue-500"></span>
                                {v.city}, {v.country}
                              </div>
                            </td>
                            <td className="px-6 py-4 text-xs text-zinc-500 truncate max-w-[150px]">{v.org}</td>
                            <td className="px-6 py-4">
                              <span className="bg-primary/10 text-primary border border-primary/20 px-3 py-1.5 rounded-lg text-xs font-medium">
                                {v.currentChannel}
                              </span>
                            </td>
                          </tr>
                        ))
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          )}

          {/* TAB: ANALYTICS */}
          {activeTab === 'analytics' && (
            <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
              <header className="mb-8 hidden lg:block">
                <h2 className="text-3xl font-bold text-white tracking-tight">Advanced Analytics</h2>
                <p className="text-zinc-400 mt-1">Historical data and permanent visitor insights.</p>
              </header>

              <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
                {/* Top Countries */}
                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg">
                  <h3 className="text-xl font-bold text-white mb-6 flex items-center gap-2">
                    <BarChart3 className="text-primary"/> Top Visiting Countries
                  </h3>
                  <div className="space-y-4">
                    {topCountries.length === 0 ? (
                      <p className="text-zinc-500 text-sm">No historical data available yet.</p>
                    ) : (
                      topCountries.map(([country, count], i) => (
                        <div key={country} className="flex flex-col gap-2">
                          <div className="flex justify-between text-sm">
                            <span className="text-zinc-300">{country}</span>
                            <span className="text-white font-medium">{count} visits</span>
                          </div>
                          <div className="w-full bg-black/50 rounded-full h-2">
                            <div className="bg-primary h-2 rounded-full" style={{ width: `${Math.min(100, (count / analyticsEvents.length) * 100)}%` }}></div>
                          </div>
                        </div>
                      ))
                    )}
                  </div>
                </div>

                {/* Top Channels */}
                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg">
                  <h3 className="text-xl font-bold text-white mb-6 flex items-center gap-2">
                    <Tv className="text-primary"/> Most Popular Channels
                  </h3>
                  <div className="space-y-4">
                    {topChannels.length === 0 ? (
                      <p className="text-zinc-500 text-sm">No historical data available yet.</p>
                    ) : (
                      topChannels.map(([channel, count], i) => (
                        <div key={channel} className="flex items-center justify-between p-3 bg-black/30 rounded-xl border border-white/5">
                          <div className="flex items-center gap-3">
                            <div className="w-8 h-8 rounded bg-primary/20 flex items-center justify-center font-bold text-primary text-xs">{i+1}</div>
                            <span className="text-zinc-300 text-sm font-medium">{channel}</span>
                          </div>
                          <span className="text-white font-bold bg-white/10 px-3 py-1 rounded-lg text-xs">{count} views</span>
                        </div>
                      ))
                    )}
                  </div>
                </div>
              </div>

              {/* All History Table */}
              <div className="bg-zinc-900/60 backdrop-blur-xl p-6 rounded-2xl border border-white/5 shadow-lg">
                <h3 className="text-xl font-bold text-white mb-6">Historical Sessions (All Time)</h3>
                <div className="overflow-x-auto custom-scrollbar border border-white/5 rounded-xl max-h-96">
                  <table className="w-full text-left text-sm text-zinc-400 whitespace-nowrap">
                    <thead className="text-xs uppercase bg-black/40 text-zinc-300 sticky top-0">
                      <tr>
                        <th className="px-6 py-4 font-semibold">Date & Time</th>
                        <th className="px-6 py-4 font-semibold">Visitor IP</th>
                        <th className="px-6 py-4 font-semibold">Location</th>
                        <th className="px-6 py-4 font-semibold">Channel</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-white/5">
                      {analyticsEvents.length === 0 ? (
                        <tr><td colSpan="4" className="text-center py-8 text-zinc-500">No data found.</td></tr>
                      ) : (
                        analyticsEvents.map(v => (
                          <tr key={v.id} className="hover:bg-white/5 transition-colors">
                            <td className="px-6 py-3 text-xs">{new Date(v.timestamp).toLocaleString()}</td>
                            <td className="px-6 py-3 text-white">{v.ip}</td>
                            <td className="px-6 py-3">{v.city}, {v.country}</td>
                            <td className="px-6 py-3 text-xs">{v.currentChannel}</td>
                          </tr>
                        ))
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          )}

          {/* TAB: LOGS */}
          {activeTab === 'logs' && (
            <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
               <header className="mb-8 hidden lg:block">
                <h2 className="text-3xl font-bold text-white tracking-tight">System Logs</h2>
                <p className="text-zinc-400 mt-1">Monitor application errors, actions, and uploads.</p>
              </header>

              <div className="bg-[#0c0c0c] rounded-2xl border border-zinc-800 shadow-2xl overflow-hidden font-mono text-sm">
                <div className="flex items-center px-4 py-3 bg-zinc-900 border-b border-zinc-800 gap-2">
                  <div className="w-3 h-3 rounded-full bg-red-500"></div>
                  <div className="w-3 h-3 rounded-full bg-yellow-500"></div>
                  <div className="w-3 h-3 rounded-full bg-green-500"></div>
                  <span className="ml-4 text-zinc-500">admin-console ~ /var/log/system</span>
                </div>
                <div className="p-4 max-h-[600px] overflow-y-auto custom-scrollbar">
                  {systemLogs.length === 0 ? (
                    <div className="text-zinc-600">No system logs available yet.</div>
                  ) : (
                    systemLogs.map(log => (
                      <div key={log.id} className="mb-2 flex items-start gap-4 hover:bg-white/5 p-1 rounded">
                        <span className="text-zinc-600 shrink-0">{new Date(log.timestamp).toLocaleTimeString()}</span>
                        <span className={
                          log.type === 'error' ? 'text-red-400' :
                          log.type === 'success' ? 'text-green-400' :
                          'text-blue-400'
                        }>[{log.type.toUpperCase()}]</span>
                        <span className="text-zinc-300 break-all">{log.message}</span>
                      </div>
                    ))
                  )}
                </div>
              </div>
            </div>
          )}

          {/* TAB: PLAYLISTS */}
          {activeTab === 'playlists' && (
            <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
               <header className="mb-8 hidden lg:flex justify-between items-end">
                <div>
                  <h2 className="text-3xl font-bold text-white tracking-tight">Playlists Manager</h2>
                  <p className="text-zinc-400 mt-1">Upload and manage your M3U files and channels.</p>
                </div>
                <div className="flex gap-3">
                  <button onClick={triggerGitHubAction} className="bg-zinc-800 hover:bg-zinc-700 text-white px-4 py-2.5 rounded-xl border border-zinc-700 transition-all text-sm font-medium flex items-center gap-2 shadow-lg">
                    <RefreshCw size={16} /> Scan & Clean Dead Channels
                  </button>
                  <label className="cursor-pointer bg-gradient-to-r from-primary to-accent hover:opacity-90 text-white px-5 py-2.5 rounded-xl transition-all text-sm font-bold flex items-center gap-2 shadow-lg shadow-primary/20">
                    <Plus size={18} /> Upload M3U
                    <input type="file" accept=".m3u,.m3u8" multiple onChange={handlePlaylistUpload} className="hidden" disabled={uploading} />
                  </label>
                </div>
              </header>

              {/* Mobile Header Actions (Visible only on small screens) */}
              <div className="lg:hidden flex flex-col gap-3">
                <label className="cursor-pointer bg-gradient-to-r from-primary to-accent text-white px-4 py-3 rounded-xl transition-all text-sm font-bold flex items-center justify-center gap-2 shadow-lg shadow-primary/20 w-full">
                  <Plus size={18} /> Upload M3U
                  <input type="file" accept=".m3u,.m3u8" multiple onChange={handlePlaylistUpload} className="hidden" disabled={uploading} />
                </label>
                <button onClick={triggerGitHubAction} className="bg-zinc-800 text-white px-4 py-3 rounded-xl border border-zinc-700 transition-all text-sm font-medium flex items-center justify-center gap-2 w-full">
                  <RefreshCw size={16} /> Scan Dead Channels
                </button>
              </div>

              {uploading && (
                <div className="flex flex-col gap-3 bg-primary/10 p-6 rounded-2xl border border-primary/20 shadow-lg">
                   <div className="flex items-center justify-between text-primary font-medium">
                     <span className="flex items-center gap-2">
                       <RefreshCw className="animate-spin" size={18} /> Uploading playlists to secure storage...
                     </span>
                     <span>{Math.round(uploadProgress)}%</span>
                   </div>
                   <div className="w-full bg-black/50 rounded-full h-3 border border-primary/20 overflow-hidden">
                     <div 
                        className="bg-gradient-to-r from-primary to-accent h-3 rounded-full transition-all duration-300 ease-out" 
                        style={{ width: `${uploadProgress}%` }}
                     ></div>
                   </div>
                </div>
              )}

              <div className="bg-zinc-900/60 backdrop-blur-xl rounded-2xl border border-white/5 shadow-lg overflow-hidden">
                <div className="p-6 border-b border-white/5 bg-black/20">
                   <h3 className="text-lg font-bold text-white flex items-center gap-2">
                    <List className="text-primary"/> Current Uploads
                  </h3>
                </div>
                <div className="p-6 space-y-3 max-h-[600px] overflow-y-auto custom-scrollbar">
                  {playlists.length === 0 && !uploading && (
                    <div className="flex flex-col items-center justify-center py-16 text-zinc-500 bg-black/20 rounded-xl border border-dashed border-white/10">
                      <List size={48} className="mb-4 opacity-20" />
                      <p className="text-lg">No playlists found</p>
                      <p className="text-sm">Upload an M3U file to start streaming.</p>
                    </div>
                  )}
                  {playlists.map(pl => (
                    <div key={pl.id} className="group flex flex-col sm:flex-row items-start sm:items-center justify-between bg-black/40 hover:bg-white/5 p-5 rounded-xl border border-white/5 hover:border-white/10 transition-all gap-4">
                      <div className="flex items-center gap-4 overflow-hidden w-full">
                        <div className="p-3 bg-zinc-800/50 rounded-xl border border-white/5">
                          <List size={20} className="text-zinc-400" />
                        </div>
                        <div className="overflow-hidden">
                          <h4 className="truncate text-base font-semibold text-zinc-200">{pl.name}</h4>
                          <div className="flex items-center gap-3 mt-1.5">
                            <p className="text-xs text-zinc-500">Uploaded: {new Date(pl.createdAt).toLocaleString()}</p>
                            <span className="text-xs bg-primary/20 text-primary border border-primary/30 px-2 py-0.5 rounded font-medium">
                              {pl.channelCount ? pl.channelCount.toLocaleString() : '0'} Channels
                            </span>
                          </div>
                        </div>
                      </div>
                      <button onClick={() => deletePlaylist(pl)} className="w-full sm:w-auto text-red-400 hover:text-white px-4 py-2 hover:bg-red-500 rounded-lg transition-all flex items-center justify-center gap-2 bg-red-500/10 sm:bg-transparent sm:opacity-0 sm:group-hover:opacity-100">
                        <Trash2 size={16} /> <span className="sm:hidden">Delete</span>
                      </button>
                    </div>
                  ))}
                </div>
              </div>
            </div>
          )}

          {/* TAB: SETTINGS */}
          {activeTab === 'settings' && (
            <div className="space-y-8 animate-in fade-in slide-in-from-bottom-4 duration-500">
               <header className="mb-8 hidden lg:block">
                <h2 className="text-3xl font-bold text-white tracking-tight">Site Settings</h2>
                <p className="text-zinc-400 mt-1">Configure your platform appearance and integrations.</p>
              </header>

              <div className="grid grid-cols-1 lg:grid-cols-2 gap-8">
                {/* Branding & Appearance */}
                <div className="bg-zinc-900/60 backdrop-blur-xl p-6 md:p-8 rounded-2xl border border-white/5 shadow-lg space-y-6">
                  <h3 className="text-xl font-bold text-white pb-4 border-b border-white/5 flex items-center gap-2">
                    <ImageIcon className="text-primary"/> Branding & Appearance
                  </h3>
                  
                  <div className="space-y-5">
                    <div>
                      <label className="block text-sm font-medium mb-2 text-zinc-400">Website Title</label>
                      <input type="text" value={settings.title} onChange={e => setSettings({...settings, title: e.target.value})} className="w-full bg-black/50 p-3.5 rounded-xl border border-white/10 focus:border-primary focus:ring-1 focus:ring-primary outline-none text-white transition-all" placeholder="e.g. AloIPTV Premium" />
                    </div>
                    
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-5">
                      <div>
                        <label className="block text-sm font-medium mb-2 text-zinc-400">Logo Image</label>
                        <div className="flex items-center gap-3">
                          {settings.logoUrl ? (
                            <img src={settings.logoUrl} alt="Logo" className="w-14 h-14 rounded-xl object-cover border border-white/10 bg-black/50" />
                          ) : (
                            <div className="w-14 h-14 rounded-xl border border-white/10 bg-black/50 flex items-center justify-center"><ImageIcon size={24} className="text-zinc-500" /></div>
                          )}
                          <label className="cursor-pointer bg-white/5 hover:bg-white/10 px-4 py-2.5 rounded-xl transition-all text-sm flex items-center gap-2 border border-white/10 text-white font-medium">
                            <Upload size={16} /> Upload
                            <input type="file" accept="image/*" onChange={(e) => handleImageSelect(e, 'logoUrl')} className="hidden" />
                          </label>
                        </div>
                      </div>
                      <div>
                        <label className="block text-sm font-medium mb-2 text-zinc-400">Brand Color</label>
                        <div className="flex gap-2">
                          <input type="color" value={settings.themeColor} onChange={e => setSettings({...settings, themeColor: e.target.value})} className="h-14 w-14 rounded-xl border-0 bg-transparent cursor-pointer p-0" />
                          <input type="text" value={settings.themeColor} onChange={e => setSettings({...settings, themeColor: e.target.value})} className="flex-1 bg-black/50 p-3.5 rounded-xl border border-white/10 focus:border-primary outline-none text-white transition-all uppercase" />
                        </div>
                      </div>
                    </div>

                    <div>
                      <label className="block text-sm font-medium mb-2 text-zinc-400">Header Banner Image</label>
                      <div className="flex flex-col gap-3">
                        {settings.headerImage ? (
                          <div className="relative group rounded-xl overflow-hidden border border-white/10 shadow-lg">
                            <img src={settings.headerImage} alt="Header" className="w-full h-32 object-cover" />
                            <div className="absolute inset-0 bg-black/60 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center backdrop-blur-sm">
                               <label className="cursor-pointer bg-white text-black px-5 py-2.5 rounded-xl font-bold text-sm shadow-xl hover:scale-105 transition-transform">
                                Change Banner
                                <input type="file" accept="image/*" onChange={(e) => handleImageSelect(e, 'headerImage')} className="hidden" />
                              </label>
                            </div>
                          </div>
                        ) : (
                           <label className="cursor-pointer bg-black/50 hover:bg-black/80 p-8 rounded-xl transition-all flex flex-col items-center justify-center gap-3 border-2 border-dashed border-white/10 hover:border-primary text-zinc-500 hover:text-white">
                            <Upload size={32} />
                            <span className="text-sm font-medium">Click to upload header banner</span>
                            <input type="file" accept="image/*" onChange={(e) => handleImageSelect(e, 'headerImage')} className="hidden" />
                          </label>
                        )}
                      </div>
                    </div>
                  </div>
                </div>

                {/* Integrations & Save */}
                <div className="space-y-8">
                  <div className="bg-zinc-900/60 backdrop-blur-xl p-6 md:p-8 rounded-2xl border border-white/5 shadow-lg space-y-6">
                    <h3 className="text-xl font-bold text-white pb-4 border-b border-white/5 flex items-center gap-2">
                      <Settings className="text-primary"/> Integrations
                    </h3>
                    
                    <div className="space-y-4">
                      <p className="text-sm text-zinc-400 mb-4 bg-primary/5 p-4 rounded-xl border border-primary/10">Configure your GitHub credentials to enable the automatic Dead Channel Scanner action.</p>
                      <div>
                        <label className="block text-sm font-medium mb-2 text-zinc-400">GitHub Repository Path</label>
                        <input type="text" placeholder="e.g., username/repo-name" value={settings.githubRepo} onChange={e => setSettings({...settings, githubRepo: e.target.value})} className="w-full bg-black/50 p-3.5 rounded-xl border border-white/10 focus:border-primary outline-none text-white transition-all" />
                      </div>
                      <div>
                        <label className="block text-sm font-medium mb-2 text-zinc-400">GitHub PAT (Personal Access Token)</label>
                        <input type="password" placeholder="ghp_xxxxxxxxxxxxxxxxxxxx" value={settings.githubPat} onChange={e => setSettings({...settings, githubPat: e.target.value})} className="w-full bg-black/50 p-3.5 rounded-xl border border-white/10 focus:border-primary outline-none text-white transition-all font-mono" />
                      </div>
                    </div>
                  </div>

                  <button onClick={saveSettings} className="w-full bg-gradient-to-r from-primary to-accent hover:opacity-90 text-white font-bold py-4 rounded-xl transition-all flex items-center justify-center gap-2 shadow-xl shadow-primary/20 text-lg">
                    <Save size={20} /> Save All Configurations
                  </button>
                </div>

              </div>
            </div>
          )}

        </div>
      </main>

      {/* Cropper Modal (Unchanged) */}
      {imageSrc && (
        <div className="fixed inset-0 bg-black/95 z-[100] flex flex-col backdrop-blur-md">
          <div className="flex justify-between items-center p-6 border-b border-white/10">
            <h3 className="text-xl font-bold text-white">Crop Image</h3>
            <button onClick={() => setImageSrc(null)} className="text-zinc-400 hover:text-white transition-colors bg-white/5 hover:bg-white/10 p-2 rounded-full"><X size={24} /></button>
          </div>
          <div className="relative flex-1">
            <Cropper
              image={imageSrc}
              crop={crop}
              zoom={zoom}
              aspect={aspectRatio}
              onCropChange={setCrop}
              onCropComplete={onCropComplete}
              onZoomChange={setZoom}
            />
          </div>
          <div className="bg-zinc-900/90 p-8 flex flex-col gap-6 items-center border-t border-white/10">
            <input
              type="range"
              value={zoom}
              min={1}
              max={3}
              step={0.1}
              onChange={(e) => setZoom(e.target.value)}
              className="w-full max-w-md accent-primary h-2 bg-zinc-800 rounded-lg appearance-none cursor-pointer"
            />
            <button onClick={saveCroppedImage} className="bg-primary hover:bg-primary/90 text-white font-bold py-3 px-12 rounded-xl transition-all shadow-[0_0_20px_rgba(var(--primary-rgb),0.4)]">
              Crop & Save
            </button>
          </div>
        </div>
      )}

    </div>
  );
}
