import {render, screen} from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import {describe, expect, it} from 'vitest';
import {mockApi} from './helpers';
import {ApiError} from '../api';
import {errorMessage} from '../messages';

const show = (n: unknown) => render(<div>{n as never}</div>);

describe('errorMessage', () => {
  it('shows the organization limit from the API with the domain', () => {
    show(errorMessage(new ApiError(409, 'trial_limit_reached', {scope: 'organization', domain: 'acme.com', limit: 5}), 'x'));
    expect(screen.getByText('acme.com is running Pro on 5 clusters')).toBeInTheDocument();
    expect(screen.getByText(/shared by everyone on your company's email domain, up to 5 clusters/)).toBeInTheDocument();
    expect(screen.getByRole('link', {name: 'Request more clusters'})).toHaveAttribute('href', 'mailto:hello@kwatch.dev');
  });

  it('shows the account limit from the API', () => {
    show(errorMessage(new ApiError(409, 'trial_limit_reached', {scope: 'account', limit: 2}), 'x'));
    expect(screen.getByText('You are running Pro on 2 clusters')).toBeInTheDocument();
  });

  it('sends a more_clusters request with an editable prefilled message', async () => {
    const {calls} = mockApi({'POST /support': {status: 202, body: {ref: 'KW-1'}}});
    const user = userEvent.setup();
    show(errorMessage(new ApiError(409, 'trial_limit_reached', {scope: 'account', limit: 2}), 'x', undefined, 'lic_1'));
    await user.click(screen.getByRole('button', {name: 'Request more clusters'}));
    const box = screen.getByLabelText('Your message');
    expect(box).toHaveValue('We run 2 clusters and want Pro on all of them.');
    await user.clear(box);
    await user.type(box, 'We run 8 clusters and want Pro on all of them.');
    await user.click(screen.getByRole('button', {name: 'Send request'}));
    expect(await screen.findByText(/Request sent/)).toBeInTheDocument();
    const body = JSON.parse(String(calls.find((c) => c.key === 'POST /support')!.init.body));
    expect(body).toEqual({license: 'lic_1', topic: 'more_clusters', message: 'We run 8 clusters and want Pro on all of them.'});
  });

  it('explains when the daily request cap is reached', async () => {
    mockApi({'POST /support': {status: 429, body: {error: 'support_limit', limit: 3}}});
    const user = userEvent.setup();
    show(errorMessage(new ApiError(409, 'trial_limit_reached', {scope: 'organization', domain: 'acme.com', limit: 5}), 'x', undefined, 'lic_1'));
    await user.click(screen.getByRole('button', {name: 'Request more clusters'}));
    await user.click(screen.getByRole('button', {name: 'Send request'}));
    expect(await screen.findByText(/most requests for today/)).toBeInTheDocument();
  });

  it('maps the other codes', () => {
    expect(errorMessage(new ApiError(0, 'network'), 'f')).toMatch(/Could not reach/);
    expect(errorMessage(new ApiError(429, 'transfer_limit'), 'f')).toMatch(/No moves left/);
    expect(errorMessage(new ApiError(429, 'regenerate_limit'), 'f')).toMatch(/3 times a day/);
    expect(errorMessage(new ApiError(400, 'disposable_email'), 'f')).toMatch(/Disposable/);
    expect(errorMessage(new ApiError(400, 'invalid_email'), 'f')).toMatch(/valid email/);
    expect(errorMessage(new ApiError(429, 'rate_limited'), 'f')).toMatch(/Too many/);
    expect(errorMessage(new ApiError(401, 'unauthorized'), 'f')).toMatch(/sign in again/);
    expect(errorMessage(new ApiError(500), 'fallback text')).toBe('fallback text');
  });

  it('never says trial', () => {
    const codes = ['network', 'transfer_limit', 'regenerate_limit', 'disposable_email', 'invalid_email', 'turnstile_failed'];
    for (const c of codes) expect(String(errorMessage(new ApiError(400, c), 'f'))).not.toMatch(/trial/i);
  });
});
