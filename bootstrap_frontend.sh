#!/usr/bin/env bash
set -e

APP_NAME="resume-tailor-ui"

# Create Angular 19 project
npx -y @angular/cli@19 new $APP_NAME --routing --style=scss --skip-git
cd $APP_NAME

# Install dependencies
npm install axios razorpay

# Environment config
mkdir -p src/environments
cat > src/environments/environment.ts << 'EOF'
export const environment = {
  production: false,
  apiUrl: 'http://localhost:5000' // backend URL
};
EOF

# Service
mkdir -p src/app/services
cat > src/app/services/resume.service.ts << 'EOF'
import { Injectable } from '@angular/core';
import axios from 'axios';
import { environment } from '../../environments/environment';

@Injectable({ providedIn: 'root' })
export class ResumeService {
  api = environment.apiUrl;

  async uploadResume(file: File) {
    const formData = new FormData();
    formData.append('resume', file);
    const res = await axios.post(`${this.api}/upload-resume`, formData);
    return res.data;
  }

  async extractKeywords(jobDescription: string) {
    const res = await axios.post(`${this.api}/extract-keywords`, { jobDescription });
    return res.data;
  }

  async tailorResume(resumeText: string, keywords: string[]) {
    const res = await axios.post(`${this.api}/tailor-resume`, { resumeText, keywords });
    return res.data;
  }

  async atsScore(tailoredResume: string, jobDescription: string) {
    const res = await axios.post(`${this.api}/ats-score`, { tailoredResume, jobDescription });
    return res.data;
  }

  async exportResume(content: string, format: 'pdf' | 'docx') {
    const res = await axios.post(`${this.api}/export`, { content, format });
    return res.data;
  }

  async checkout(amount: number) {
    const res = await axios.post(`${this.api}/payment/checkout`, { amount, currency: 'INR', gateway: 'razorpay' });
    return res.data;
  }
}
EOF

# Component
ng generate component components/resume-tailor --skip-tests

cat > src/app/components/resume-tailor/resume-tailor.component.ts << 'EOF'
import { Component } from '@angular/core';
import { ResumeService } from '../../services/resume.service';

@Component({
  selector: 'app-resume-tailor',
  templateUrl: './resume-tailor.component.html',
  styleUrls: ['./resume-tailor.component.scss']
})
export class ResumeTailorComponent {
  resumeText = '';
  jobDescription = '';
  keywords: string[] = [];
  tailoredResume = '';
  atsScore: any;

  constructor(private resumeService: ResumeService) {}

  async onFileSelected(event: any) {
    const file = event.target.files[0];
    const data = await this.resumeService.uploadResume(file);
    this.resumeText = data.text;
  }

  async extractKeywords() {
    const data = await this.resumeService.extractKeywords(this.jobDescription);
    this.keywords = data.keywords;
  }

  async tailor() {
    const data = await this.resumeService.tailorResume(this.resumeText, this.keywords);
    this.tailoredResume = data.tailoredResume;
  }

  async score() {
    const data = await this.resumeService.atsScore(this.tailoredResume, this.jobDescription);
    this.atsScore = data;
  }

  async export(format: 'pdf' | 'docx') {
    const data = await this.resumeService.exportResume(this.tailoredResume, format);
    window.open(`${this.resumeService.api}${data.fileUrl}`, '_blank');
  }

  async payAndExport() {
    const order = await this.resumeService.checkout(9900); // ₹99
    const options: any = {
      key: order.key_id,
      amount: order.amount,
      currency: order.currency,
      order_id: order.orderId,
      name: 'Resume Tailor Agent',
      description: 'Payment for tailored resume',
      handler: async () => {
        alert('Payment successful!');
        await this.export('pdf');
      }
    };
    const rzp = new (window as any).Razorpay(options);
    rzp.open();
  }
}
EOF

# Template
cat > src/app/components/resume-tailor/resume-tailor.component.html << 'EOF'
<div class="container">
  <h2>Resume Tailoring Agent</h2>

  <input type="file" (change)="onFileSelected($event)" />
  <textarea [(ngModel)]="jobDescription" placeholder="Paste job description"></textarea>
  <button (click)="extractKeywords()">Extract Keywords</button>

  <div *ngIf="keywords.length">
    <h3>Keywords</h3>
    <p>{{ keywords.join(', ') }}</p>
  </div>

  <button (click)="tailor()">Tailor Resume</button>

  <div *ngIf="tailoredResume">
    <h3>Tailored Resume</h3>
    <pre>{{ tailoredResume }}</pre>
    <button (click)="score()">Check ATS Score</button>
    <button (click)="payAndExport()">Pay & Export PDF</button>
  </div>

  <div *ngIf="atsScore">
    <h3>ATS Score: {{ atsScore.score }}%</h3>
    <p>Matched: {{ atsScore.matched.join(', ') }}</p>
    <p>Missing: {{ atsScore.missing.join(', ') }}</p>
  </div>
</div>
EOF

# Add FormsModule to app.module.ts
sed -i "s/imports: 

\[/imports: [FormsModule, /" src/app/app.module.ts
sed -i "1i import { FormsModule } from '@angular/forms';" src/app/app.module.ts

echo "✅ Angular 19 frontend scaffolded successfully."
echo "Next steps:"
echo "1) cd $APP_NAME"
echo "2) npm start"
echo "3) Open http://localhost:4200"
