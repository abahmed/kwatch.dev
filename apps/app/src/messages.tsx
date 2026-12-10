import {useState} from 'react';
import type {FormEvent, ReactNode} from 'react';
import {ApiError, sendSupport} from './api';
import {CONTACT_URL} from './config';

const NETWORK = 'Could not reach the kwatch service. Check your connection and try again.';

export function LimitNotice({
  scope,
  domain,
  limit,
  license,
}: {
  scope?: string;
  domain?: string;
  limit?: number;
  /** An active license of the account. Support requests are sent against it. */
  license?: string;
}) {
  const org = scope === 'organization';
  const n = limit ?? (org ? 5 : 2);
  const [open, setOpen] = useState(false);
  const [text, setText] = useState(`We run ${n} clusters and want Pro on all of them.`);
  const [state, setState] = useState<'idle' | 'sending' | 'sent'>('idle');
  const [error, setError] = useState('');

  async function send(e: FormEvent) {
    e.preventDefault();
    if (!license) return;
    setState('sending');
    setError('');
    try {
      await sendSupport({license, topic: 'more_clusters', message: text.trim()});
      setState('sent');
    } catch (err) {
      setState('idle');
      const x = err as ApiError;
      setError(
        x?.code === 'support_limit'
          ? 'You have sent the most requests for today. Try again tomorrow.'
          : x?.code === 'message_too_short'
            ? 'Add a little more detail (at least 20 characters).'
            : 'Could not send your request. Please try again.',
      );
    }
  }

  return (
    <div className="limit" role="alert">
      <p className="limit-title">
        {org ? `${domain ?? 'Your company'} is running` : 'You are running'} Pro on {n} clusters
      </p>
      <p>
        {org
          ? `Pro is shared by everyone on your company's email domain, up to ${n} clusters.`
          : `Pro covers up to ${n} clusters on a personal email.`}{' '}
        Need more? Ask from your account.
      </p>
      {state === 'sent' ? (
        <p role="status">Request sent. We will reply by email.</p>
      ) : license ? (
        open ? (
          <form onSubmit={send}>
            <label className="small" htmlFor="more-clusters-msg">Your message</label>
            <textarea
              id="more-clusters-msg"
              rows={3}
              value={text}
              onChange={(e) => setText(e.target.value)}
            />
            {error && <p className="small" role="alert">{error}</p>}
            <button type="submit" className="btn btn-primary" disabled={state === 'sending'}>
              {state === 'sending' ? 'Sending…' : 'Send request'}
            </button>
          </form>
        ) : (
          <button type="button" className="btn-action" onClick={() => setOpen(true)}>
            Request more clusters
          </button>
        )
      ) : (
        <p>
          <a href={CONTACT_URL}>Request more clusters</a>
        </p>
      )}
    </div>
  );
}

/** Maps an API failure to the text shown to the person. */
export function errorMessage(err: unknown, fallback: string, limit?: number, license?: string): ReactNode {
  const e = err as ApiError;
  switch (e?.code) {
    case 'network':
      return NETWORK;
    case 'trial_limit_reached':
    case 'trial_already_used':
      return <LimitNotice scope={e.scope} domain={e.domain} limit={e.limit ?? limit} license={license} />;
    case 'transfer_limit':
      return 'No moves left for this license this month. Email hello@kwatch.dev if you need another.';
    case 'regenerate_limit':
      return 'You can replace keys 3 times a day. Try again tomorrow.';
    case 'revoked':
      return 'This license was revoked, so its key is no longer available.';
    case 'not_found':
      return 'We could not find that license. Reload the page and try again.';
    case 'rate_limited':
      return 'Too many requests. Wait a minute, then try again.';
    case 'disposable_email':
      return 'Disposable email addresses are not accepted. Please use a permanent address.';
    case 'invalid_email':
      return 'That does not look like a valid email address.';
    case 'link_other_browser':
      return 'This link only works in the browser where you asked for it. Open it there, or get a new link.';
    case 'reauth_required':
      return 'This needs a recent sign-in. Sign in again, then try again.';
    case 'turnstile_failed':
      return 'The verification check failed. Please try again.';
  }
  if (e?.status === 429) return 'Too many attempts. Please wait a few minutes and try again.';
  if (e?.status === 401) return 'Your session expired. Please sign in again.';
  return fallback;
}
