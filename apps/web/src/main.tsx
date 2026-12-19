import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router';
import '@fontsource-variable/inter/wght.css';
import '@fontsource/noto-sans-sinhala/sinhala-500.css';
import '@fontsource/noto-sans-tamil/tamil-500.css';
import 'virtual:tokens.css';
import './design/base.css';
import './design/components.css';
import './design/pages.css';
import { App } from './app/App';
import { PrefsProvider } from './app/prefs';
import { SessionProvider } from './app/session';
import { RepoContext } from './data/context';
import { MockBankingRepository } from './data/MockBankingRepository';
import { ToastProvider } from './design/overlays';

const repository = new MockBankingRepository();

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <RepoContext.Provider value={repository}>
      <PrefsProvider>
        <BrowserRouter>
          <SessionProvider>
            <ToastProvider>
              <App />
            </ToastProvider>
          </SessionProvider>
        </BrowserRouter>
      </PrefsProvider>
    </RepoContext.Provider>
  </StrictMode>,
);
