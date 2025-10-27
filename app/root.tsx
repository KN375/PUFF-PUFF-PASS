import {
  Links,
  Meta,
  Outlet,
  Scripts,
  useRouteError,
  ScrollRestoration,
  isRouteErrorResponse,
} from '@remix-run/react';
import type { LinksFunction } from '@remix-run/node';
import appStyles from '~/styles/app.css?url';
import resetStyles from '~/styles/reset.css?url';

export const links: LinksFunction = () => [
  { rel: 'stylesheet', href: resetStyles },
  { rel: 'stylesheet', href: appStyles },
];

export function Layout({ children }: { children?: React.ReactNode }) {
  return (
    <html lang="en" className="dark">
      <head>
        <meta charSet="utf-8" />
        <meta name="viewport" content="width=device-width,initial-scale=1" />
        <meta name="description" content="Secure E2E encrypted chat and calling app" />
        <title>Secure Chat - E2E Encrypted Messaging</title>
        <Meta />
        <Links />
      </head>
      <body>
        {children}
        <ScrollRestoration />
        <Scripts />
      </body>
    </html>
  );
}

export default function App() {
  return <Outlet />;
}

export function ErrorBoundary() {
  const error = useRouteError();
  let errorMessage = 'Unknown error';
  let errorStatus = 500;

  if (isRouteErrorResponse(error)) {
    errorMessage = error?.data?.message ?? error.data;
    errorStatus = error.status;
  } else if (error instanceof Error) {
    errorMessage = error.message;
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-dark-50">
      <div className="text-center">
        <h1 className="text-6xl font-bold text-primary-500">{errorStatus}</h1>
        <h2 className="mt-4 text-2xl font-semibold text-gray-100">Oops! Something went wrong</h2>
        {errorMessage && (
          <div className="mt-6 rounded-lg bg-dark-100 p-4">
            <pre className="text-sm text-gray-300">{errorMessage}</pre>
          </div>
        )}
        <a
          href="/"
          className="mt-8 inline-block rounded-lg bg-primary-600 px-6 py-3 text-white hover:bg-primary-700"
        >
          Go Home
        </a>
      </div>
    </div>
  );
}
