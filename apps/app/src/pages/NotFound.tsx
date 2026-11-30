import {Link} from 'react-router-dom';
import {Card, usePageTitle} from '../components';
import {DOCS_URL, SITE_URL} from '../config';

export default function NotFound() {
  usePageTitle('Page not found');
  return (
    <Card>
      <p className="eyebrow">404 · page</p>
      <h1>This page isn't scheduled anywhere.</h1>
      <p className="lead">An old or mistyped link. Start from the home page, or head to the docs or support.</p>
      <div className="actions">
        <Link className="btn btn-primary" to="/">Go home</Link>
        <a className="btn" href={DOCS_URL}>Search the docs</a>
        <a className="btn" href={`${SITE_URL}/support`}>Get help</a>
      </div>
    </Card>
  );
}
