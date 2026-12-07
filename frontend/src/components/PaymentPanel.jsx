import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import api from '../api/axios';

const fmt = (n) => `$${Number(n).toFixed(2)}`;

export default function PaymentPanel({ projectId, projectStatus, isOwner }) {
  const [info, setInfo] = useState(null);
  const [balance, setBalance] = useState(null);
  const [msg, setMsg] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  const load = async () => {
    try {
      const p = await api.get(`/projects/${projectId}/payment`);
      setInfo(p.data);
      if (isOwner) {
        const w = await api.get('/wallet');
        setBalance(w.data.balance);
      }
    } catch {
      setInfo(null);
    }
  };

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [projectId, projectStatus, isOwner]);

  const fund = async () => {
    if (!window.confirm(`Move ${fmt(info.agreedAmount)} from your wallet into escrow?`)) return;
    setBusy(true);
    setMsg('');
    setError('');
    try {
      await api.post(`/projects/${projectId}/fund`);
      setMsg('Funds are now held in escrow.');
      await load();
    } catch (err) {
      setError(err.response?.data?.message || 'Could not fund the project');
    } finally {
      setBusy(false);
    }
  };

  if (!info || info.agreedAmount === null) return null;
  const pay = info.payment;

  return (
    <div className="card">
      <h2 style={{ marginTop: 0 }}>Payment (simulation)</h2>
      <p className="muted">Agreed price: {fmt(info.agreedAmount)}. Money is held in escrow until the project is completed.</p>
      {msg && <div className="success">{msg}</div>}
      {error && <div className="error">{error}</div>}

      {!pay && isOwner && projectStatus !== 'completed' && (
        <>
          <p>Wallet balance: <b>{balance === null ? '...' : fmt(balance)}</b></p>
          <button className="btn" onClick={fund} disabled={busy}>
            {busy ? 'Working...' : `Fund escrow (${fmt(info.agreedAmount)})`}
          </button>{' '}
          <Link className="btn small gray" to="/wallet">Open wallet</Link>
        </>
      )}
      {!pay && !isOwner && <p className="muted">The client has not funded escrow yet.</p>}
      {!pay && projectStatus === 'completed' && <p className="muted">This project was completed without escrow.</p>}

      {pay && pay.status === 'held' && (
        <p><span className="status in_progress">held in escrow</span> {fmt(pay.amount)} is secured and will be released when the project is completed.</p>
      )}
      {pay && pay.status === 'released' && (
        <p><span className="status completed">released</span> {fmt(pay.amount)} was paid to the freelancer.</p>
      )}
    </div>
  );
}