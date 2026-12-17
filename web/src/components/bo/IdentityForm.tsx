'use client';
// Dossier d'identité du vendeur : photos de la pièce (recto/verso ou passeport) et selfie vidéo de 3 s
// où il dit « 1, 2, 3 ». Les photos sont réduites dans le téléphone avant l'envoi (données mobiles chères).
import { type FormEvent, useEffect, useRef, useState, useTransition } from 'react';
import { saveIdentity } from '@/app/(bo)/actions.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { IdentityDocumentType, ShopIdentity } from '@/lib/bo/types.ts';

const MAX_PX = 1600;
const SECONDS = 3;

/** Réduit une photo à 1600 px de côté en JPEG ; renvoie l'original si le navigateur ne sait pas faire. */
async function shrink(file: File): Promise<File> {
  try {
    const bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
    const scale = Math.min(1, MAX_PX / Math.max(bitmap.width, bitmap.height));
    const canvas = document.createElement('canvas');
    canvas.width = Math.round(bitmap.width * scale);
    canvas.height = Math.round(bitmap.height * scale);
    canvas.getContext('2d')!.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
    bitmap.close();
    const blob = await new Promise<Blob | null>((ok) => canvas.toBlob(ok, 'image/jpeg', 0.85));
    return blob && blob.size < file.size ? new File([blob], file.name.replace(/\.\w+$/, '') + '.jpg', { type: 'image/jpeg' }) : file;
  } catch {
    return file;
  }
}

function PhotoField({ l, name, label, done, file, onChange }: {
  l: string; name: string; label: string; done: boolean; file: File | null; onChange: (f: File | null) => void;
}) {
  const [url, setUrl] = useState<string | null>(null);
  useEffect(() => {
    if (!file) { setUrl(null); return; }
    const u = URL.createObjectURL(file);
    setUrl(u);
    return () => URL.revokeObjectURL(u);
  }, [file]);
  return (
    <div className="bo-id-slot">
      <strong>{label}</strong>
      {url ? <img src={url} alt={label} /> : <span className={`small ${done ? '' : 'muted'}`}>{done ? `✓ ${tb(l, 'id_sent')}` : tb(l, 'id_missing')}</span>}
      <label className="btn btn-outline btn-sm">
        {file || done ? tb(l, 'id_retake') : tb(l, 'id_take_photo')}
        <input
          type="file" name={name} accept="image/jpeg,image/png,image/webp" capture="environment" hidden
          onChange={async (e) => { const f = e.target.files?.[0]; onChange(f ? await shrink(f) : null); }}
        />
      </label>
    </div>
  );
}

type RecState = 'idle' | 'live' | 'ready' | 'recording' | 'done' | 'error';

function pickMime(): string {
  for (const t of ['video/mp4', 'video/webm;codecs=vp8,opus', 'video/webm']) {
    if (typeof MediaRecorder !== 'undefined' && MediaRecorder.isTypeSupported(t)) return t;
  }
  return '';
}

/** Selfie vidéo : caméra frontale, compte « 1, 2, 3 » affiché pendant 3 secondes d'enregistrement. */
function SelfieRecorder({ l, done, video, onChange }: { l: string; done: boolean; video: File | null; onChange: (f: File | null) => void }) {
  const [state, setState] = useState<RecState>('idle');
  const [count, setCount] = useState(0);
  const [url, setUrl] = useState<string | null>(null);
  const live = useRef<HTMLVideoElement>(null);
  const stream = useRef<MediaStream | null>(null);

  const stop = () => { stream.current?.getTracks().forEach((t) => t.stop()); stream.current = null; };
  useEffect(() => stop, []);
  useEffect(() => {
    if (!video) { setUrl(null); return; }
    const u = URL.createObjectURL(video);
    setUrl(u);
    return () => URL.revokeObjectURL(u);
  }, [video]);

  const open = async () => {
    try {
      stream.current = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: 'user', width: { ideal: 640 }, height: { ideal: 480 } },
        audio: true,
      });
      setState('live');
      requestAnimationFrame(() => { if (live.current) { live.current.srcObject = stream.current; void live.current.play(); } });
    } catch {
      setState('error');
    }
  };

  const record = () => {
    if (!stream.current) return;
    const mime = pickMime();
    const rec = new MediaRecorder(stream.current, { ...(mime ? { mimeType: mime } : {}), videoBitsPerSecond: 700_000 });
    const chunks: Blob[] = [];
    rec.ondataavailable = (e) => { if (e.data.size) chunks.push(e.data); };
    rec.onstop = () => {
      const type = (rec.mimeType || mime || 'video/webm').split(';')[0];
      onChange(new File(chunks, `selfie.${type.includes('mp4') ? 'mp4' : 'webm'}`, { type }));
      stop();
      setState('done');
    };
    setState('ready');
    // une seconde pour se préparer, puis 1, 2, 3 pendant l'enregistrement
    setTimeout(() => {
      rec.start();
      setState('recording');
      for (let i = 0; i < SECONDS; i++) setTimeout(() => setCount(i + 1), i * 1000);
      setTimeout(() => rec.state !== 'inactive' && rec.stop(), SECONDS * 1000 + 200);
    }, 1000);
  };

  const retry = () => { onChange(null); setCount(0); void open(); };

  return (
    <div className="bo-id-selfie">
      <p className="small">{tb(l, 'id_selfie_tip')}</p>
      {(state === 'live' || state === 'ready' || state === 'recording') && (
        <div className="bo-id-live">
          <video ref={live} muted playsInline />
          {state === 'ready' && <span className="bo-id-count small">{tb(l, 'id_get_ready')}</span>}
          {state === 'recording' && <span className="bo-id-count"><small>{tb(l, 'id_say')}</small> {count}</span>}
        </div>
      )}
      {url && state !== 'live' && state !== 'ready' && state !== 'recording' && <video className="bo-id-play" src={url} controls playsInline />}
      {!url && done && state === 'idle' && <p className="small">✓ {tb(l, 'id_sent')}</p>}
      {state === 'error' && <p className="bo-flash err">{tb(l, 'id_camera_denied')}</p>}
      <p className="bo-inline">
        {state === 'idle' && <button type="button" className="btn btn-primary btn-sm" onClick={open}>{done || video ? tb(l, 'id_retake') : tb(l, 'id_open_camera')}</button>}
        {state === 'live' && <button type="button" className="btn btn-primary btn-sm" onClick={record}>● {tb(l, 'id_record')}</button>}
        {state === 'done' && <button type="button" className="btn btn-outline btn-sm" onClick={retry}>{tb(l, 'id_retake')}</button>}
        {(state === 'idle' || state === 'error') && (
          <label className="btn btn-outline btn-sm">
            {tb(l, 'id_video_file')}
            <input type="file" accept="video/*" capture="user" hidden onChange={(e) => { const f = e.target.files?.[0] ?? null; onChange(f); if (f) setState('done'); }} />
          </label>
        )}
      </p>
    </div>
  );
}

export function IdentityForm({ locale: l, identity, back }: { locale: string; identity: ShopIdentity; back: string }) {
  const [type, setType] = useState<IdentityDocumentType>(identity.document_type ?? 'national_id');
  const [front, setFront] = useState<File | null>(null);
  const [backSide, setBackSide] = useState<File | null>(null);
  const [selfie, setSelfie] = useState<File | null>(null);
  const [pending, start] = useTransition();
  const passport = type === 'passport';

  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const fd = new FormData();
    fd.set('_back', back);
    fd.set('document_type', type);
    fd.set('document_number', String(new FormData(e.currentTarget).get('document_number') ?? ''));
    if (front) fd.set('front', front);
    if (backSide && !passport) fd.set('back', backSide);
    if (selfie) fd.set('selfie', selfie);
    start(() => saveIdentity(fd));
  };

  return (
    <form onSubmit={submit} className="bo-form bo-card narrow bo-id">
      <fieldset>
        <legend>{tb(l, 'id_step_doc')}</legend>
        <div className="bo-inline">
          {(['national_id', 'passport'] as const).map((t) => (
            <label key={t} className="bo-check">
              <input type="radio" name="document_type" value={t} checked={type === t} onChange={() => setType(t)} /> {tb(l, t === 'passport' ? 'id_passport' : 'id_national_id')}
            </label>
          ))}
        </div>
      </fieldset>
      <p className="small muted">{tb(l, 'id_photo_tip')}</p>
      <div className="bo-id-slots">
        <PhotoField l={l} name="front" label={tb(l, passport ? 'id_passport_page' : 'id_front')} done={identity.has_front} file={front} onChange={setFront} />
        {!passport && <PhotoField l={l} name="back" label={tb(l, 'id_back')} done={identity.has_back} file={backSide} onChange={setBackSide} />}
      </div>
      <label>{tb(l, 'id_number')}<input name="document_number" defaultValue={identity.document_number ?? ''} maxLength={40} autoComplete="off" /></label>
      <fieldset>
        <legend>{tb(l, 'id_step_selfie')}</legend>
        <SelfieRecorder l={l} done={identity.has_selfie} video={selfie} onChange={setSelfie} />
      </fieldset>
      <p className="small muted">🔒 {tb(l, 'id_private')}</p>
      <button className="btn btn-primary" disabled={pending}>{pending ? tb(l, 'id_sending') : tb(l, 'id_send')}</button>
    </form>
  );
}
