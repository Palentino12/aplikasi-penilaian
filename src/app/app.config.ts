import { ApplicationConfig, provideZoneChangeDetection } from '@angular/core';
import { provideAnimationsAsync } from '@angular/platform-browser/animations/async';
import { provideRouter, withEnabledBlockingInitialNavigation } from '@angular/router';

import { SupabaseClient } from '@supabase/supabase-js';
import { supabase } from './core/supabase.client';
import { routes } from './app.routes';

export const appConfig: ApplicationConfig = {
  providers: [
    provideZoneChangeDetection({ eventCoalescing: true }),
    provideRouter(
      routes,
      withEnabledBlockingInitialNavigation(),
    ),
    provideAnimationsAsync(),


    { provide: SupabaseClient, useValue: supabase },
  ]
};
