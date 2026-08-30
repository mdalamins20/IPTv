import React from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { X, Moon, Sun, Info } from 'lucide-react';
import { useStore } from '../store/useStore';

export const SettingsModal = ({ isOpen, onClose }) => {
  const { theme, toggleTheme } = useStore();

  return (
    <AnimatePresence>
      {isOpen && (
        <div className="fixed inset-0 z-[200] flex items-center justify-center px-4">
          <motion.div 
            initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }}
            onClick={onClose}
            className="absolute inset-0 bg-black/60 backdrop-blur-sm"
          />
          
          <motion.div
            initial={{ opacity: 0, scale: 0.95, y: 20 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={{ opacity: 0, scale: 0.95, y: 20 }}
            className="relative w-full max-w-md bg-[#18181b] border border-white/10 rounded-2xl shadow-2xl overflow-hidden"
          >
            <div className="flex items-center justify-between p-6 border-b border-white/5 bg-white/5">
              <h2 className="text-xl font-bold text-white">Settings</h2>
              <button onClick={onClose} className="p-2 rounded-full hover:bg-white/10 text-gray-400 hover:text-white transition-colors">
                <X size={20} />
              </button>
            </div>

            <div className="p-6 space-y-6">
              {/* Theme Toggle */}
              <div className="flex items-center justify-between">
                <div>
                  <h3 className="text-white font-medium">Appearance</h3>
                  <p className="text-xs text-gray-400 mt-1">Switch between dark and light mode.</p>
                </div>
                <button 
                  onClick={toggleTheme}
                  className="w-14 h-8 rounded-full bg-black border border-white/20 relative flex items-center p-1 transition-colors cursor-pointer"
                >
                  <motion.div
                    layout
                    className="w-6 h-6 rounded-full bg-primary flex items-center justify-center text-white"
                    initial={false}
                    animate={{ x: theme === 'dark' ? 22 : 0 }}
                  >
                    {theme === 'dark' ? <Moon size={14} /> : <Sun size={14} />}
                  </motion.div>
                </button>
              </div>

              <div className="h-px bg-white/5 w-full" />

              {/* About */}
              <div className="flex items-start gap-4">
                <div className="p-3 rounded-full bg-white/5 text-primary">
                  <Info size={24} />
                </div>
                <div>
                  <h3 className="text-white font-medium">About Alo IPTV</h3>
                  <p className="text-xs text-gray-400 mt-1 leading-relaxed">
                    Premium live TV platform providing access to thousands of live channels, movies, and sports streams in stunning high definition.
                  </p>
                  <p className="text-[10px] text-gray-500 mt-3 font-mono">Version 2.0.1 (Premium)</p>
                </div>
              </div>
            </div>
            
            <div className="p-4 bg-black/40 border-t border-white/5 flex justify-end">
              <button onClick={onClose} className="px-6 py-2 rounded-xl bg-primary text-white font-bold hover:bg-primary/90 transition-colors">
                Done
              </button>
            </div>
          </motion.div>
        </div>
      )}
    </AnimatePresence>
  );
};
