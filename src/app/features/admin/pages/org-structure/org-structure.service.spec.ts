import { TestBed } from '@angular/core/testing';

import { OrgStructureService } from './org-structure.service';

describe('OrgStructureService', () => {
  let service: OrgStructureService;

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(OrgStructureService);
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });
});
