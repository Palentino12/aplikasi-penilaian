import { TestBed } from '@angular/core/testing';

import { AppraisalViewService } from './appraisal-view.service';

describe('AppraisalViewService', () => {
  let service: AppraisalViewService;

  beforeEach(() => {
    TestBed.configureTestingModule({});
    service = TestBed.inject(AppraisalViewService);
  });

  it('should be created', () => {
    expect(service).toBeTruthy();
  });
});
