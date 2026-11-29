import type {ReactElement} from 'react';
import Head from '@docusaurus/Head';
import Link from '@docusaurus/Link';

export default function NotFound(): ReactElement {
  return (
    <>
      <Head>
        <title>Page not found | kwatch docs</title>
        <meta name="robots" content="noindex, follow" />
      </Head>
      <main className="container kw-notfound">
        <p className="kw-notfound__code">404 · page</p>
        <h1>This page isn't scheduled anywhere.</h1>
        <p className="kw-notfound__lead">The link may be old or mistyped. Start from the docs home, or ask for help.</p>
        <div className="kw-notfound__links">
          <a className="kw-primary" href="https://kwatch.dev">
            Go home
          </a>
          <Link to="/">Docs</Link>
          <a href="https://kwatch.dev/support">Support</a>
        </div>
      </main>
    </>
  );
}
