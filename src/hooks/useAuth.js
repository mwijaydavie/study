import { useEffect, useState } from 'react';
import {
  watchAuth,
  signInWithGoogle,
  signInWithEmail,
  registerWithEmail,
  signOutUser,
  getFreshIdToken,
} from '../services/firebase.js';

export function useAuth() {
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const unsubscribe = watchAuth((nextUser) => {
      setUser(nextUser || null);
      setLoading(false);
    });
    return unsubscribe;
  }, []);

  return {
    user,
    loading,
    signInWithGoogle,
    signInWithEmail,
    registerWithEmail,
    signOut: signOutUser,
    getIdToken: getFreshIdToken,
  };
}
