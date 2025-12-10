import { ComponentFixture, TestBed } from '@angular/core/testing';

import { SuperiorHistoryComponent } from './superior-history.component';

describe('SuperiorHistoryComponent', () => {
  let component: SuperiorHistoryComponent;
  let fixture: ComponentFixture<SuperiorHistoryComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [SuperiorHistoryComponent]
    })
    .compileComponents();

    fixture = TestBed.createComponent(SuperiorHistoryComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
