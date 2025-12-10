import { CanActivateFn, ActivatedRouteSnapshot, Router, UrlTree } from '@angular/router';
import { inject } from '@angular/core';
import { RolesService, RoleName, resolveLandingByRoles } from './roles.service';

export const roleGuard: CanActivateFn = async (route: ActivatedRouteSnapshot): Promise<boolean | UrlTree> => {
  const router = inject(Router);
  const rolesSvc = inject(RolesService);

  const allowed = (route.data?.['roles'] as RoleName[] | undefined) ?? [];
  if (!allowed.length) return true;

  const mine = await rolesSvc.myRoles();
  const ok = mine.some(r => allowed.includes(r));
  return ok ? true : router.parseUrl(resolveLandingByRoles(mine));
};
