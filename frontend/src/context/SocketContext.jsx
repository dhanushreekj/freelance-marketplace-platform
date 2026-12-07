import { createContext, useContext, useEffect, useState } from 'react';
import { io } from 'socket.io-client';
import api from '../api/axios';
import { useAuth } from './AuthContext';
import { useToast } from './ToastContext';

const SocketContext = createContext(null);

export function SocketProvider({ children }) {
  const { user } = useAuth();
  const toast = useToast();
  const userId = user?.id;
  const [socket, setSocket] = useState(null);
  const [unread, setUnread] = useState(0);

  useEffect(() => {
    if (!userId) return;

    const s = io('http://localhost:5000', {
      auth: { token: localStorage.getItem('token') }
    });
    // store the socket once it connects (setState inside a callback, not the effect body)
    s.on('connect', () => setSocket(s));

    api.get('/notifications')
      .then((res) => setUnread(res.data.unread))
      .catch(() => {});

    s.on('notification', (n) => {
      setUnread((u) => u + 1);
      toast.info(n.message);
    });

    return () => {
      s.disconnect();
      setSocket(null);
      setUnread(0);
    };
  }, [userId, toast]);

  return (
    <SocketContext.Provider value={{ socket, unread, setUnread }}>
      {children}
    </SocketContext.Provider>
  );
}

// eslint-disable-next-line react-refresh/only-export-components
export const useSocket = () => useContext(SocketContext);