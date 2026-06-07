import React from 'react'
import ReactDOM from 'react-dom/client'
import App from './App.jsx'
import './index.css'

const allowedDomains = ['localhost', '127.0.0.1'];
if (!allowedDomains.includes(window.location.hostname) && !window.location.hostname.endsWith('netlify.app')) {
  document.body.innerHTML = '<div style="background:#000;color:#fff;height:100vh;display:flex;align-items:center;justify-content:center;font-family:sans-serif;"><h1>Access Denied. Clone Detected.</h1></div>';
  throw new Error("Clone detected");
}

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
)
