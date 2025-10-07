import { Component, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';

@Component({
  selector: 'app-resume-tailor',
  imports: [CommonModule, FormsModule],
  template: `
    <div class="min-h-screen bg-gray-50 flex items-center justify-center p-6">
      <div class="w-full max-w-3xl bg-white shadow-lg rounded-xl p-8 space-y-6">
        <h2 class="text-2xl font-bold text-gray-800 text-center">
          Resume Tailoring Agent
        </h2>

        <!-- Upload Resume -->
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-2"
            >Upload Resume</label
          >
          <input
            type="file"
            (change)="onFileSelected($event)"
            class="block w-full text-sm text-gray-700 border border-gray-300 rounded-lg cursor-pointer bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500"
          />
        </div>

        <!-- Job Description -->
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-2"
            >Paste Job Description</label
          >
          <textarea
            [(ngModel)]="jobDescription"
            rows="5"
            placeholder="Paste job description here..."
            class="w-full p-3 border border-gray-300 rounded-lg focus:ring-2 focus:ring-indigo-500 focus:outline-none"
          ></textarea>
        </div>

        <!-- Actions -->
        <div class="flex flex-wrap gap-3">
          <button
            (click)="extractKeywords()"
            class="px-4 py-2 bg-indigo-600 text-white rounded-lg hover:bg-indigo-700 transition"
          >
            Extract Keywords
          </button>
          <button
            (click)="tailor()"
            class="px-4 py-2 bg-green-600 text-white rounded-lg hover:bg-green-700 transition"
          >
            Tailor Resume
          </button>
          <button
            *ngIf="tailoredResume"
            (click)="score()"
            class="px-4 py-2 bg-yellow-500 text-white rounded-lg hover:bg-yellow-600 transition"
          >
            Check ATS Score
          </button>
          <button
            *ngIf="tailoredResume"
            (click)="export('pdf')"
            class="px-4 py-2 bg-purple-600 text-white rounded-lg hover:bg-purple-700 transition"
          >
            Export PDF
          </button>
        </div>

        <!-- Keywords -->
        <div *ngIf="keywords.length" class="bg-gray-100 p-4 rounded-lg">
          <h3 class="font-semibold text-gray-700 mb-2">Extracted Keywords</h3>
          <p class="text-sm text-gray-600">{{ keywords.join(', ') }}</p>
        </div>

        <!-- Tailored Resume -->
        <div *ngIf="tailoredResume" class="bg-gray-50 border p-4 rounded-lg">
          <h3 class="font-semibold text-gray-700 mb-2">Tailored Resume</h3>
          <pre class="whitespace-pre-wrap text-sm text-gray-800">{{
            tailoredResume
          }}</pre>
        </div>

        <!-- ATS Score -->
        <div
          *ngIf="atsScore"
          class="bg-green-50 border border-green-200 p-4 rounded-lg"
        >
          <h3 class="font-semibold text-green-700 mb-2">
            ATS Score: {{ atsScore.score }}%
          </h3>
          <p class="text-sm text-green-600">
            Matched: {{ atsScore.matched.join(', ') }}
          </p>
          <p class="text-sm text-red-600">
            Missing: {{ atsScore.missing.join(', ') }}
          </p>
        </div>
      </div>
    </div>
  `,
})
export class ResumeTailorComponent {
  resumeText = '';
  jobDescription = '';
  keywords: string[] = [];
  tailoredResume = '';
  atsScore: any;

  apiUrl = 'http://localhost:5000'; // backend URL

  private http: HttpClient = inject(HttpClient);
  constructor() {}

  async onFileSelected(event: any) {
    const file = event.target.files[0];
    const formData = new FormData();
    formData.append('resume', file);
    this.http
      .post<any>(`${this.apiUrl}/upload-resume`, formData)
      .subscribe((data) => (this.resumeText = data.text));
  }

  extractKeywords() {
    this.http
      .post<any>(`${this.apiUrl}/extract-keywords`, {
        jobDescription: this.jobDescription,
      })
      .subscribe((data) => (this.keywords = data.keywords));
  }

  tailor() {
    this.http
      .post<any>(`${this.apiUrl}/tailor-resume`, {
        resumeText: this.resumeText,
        keywords: this.keywords,
      })
      .subscribe((data) => (this.tailoredResume = data.tailoredResume));
  }

  score() {
    this.http
      .post<any>(`${this.apiUrl}/ats-score`, {
        tailoredResume: this.tailoredResume,
        jobDescription: this.jobDescription,
      })
      .subscribe((data) => (this.atsScore = data));
  }

  export(format: 'pdf' | 'docx') {
    this.http
      .post<any>(`${this.apiUrl}/export`, {
        content: this.tailoredResume,
        format,
      })
      .subscribe((data) =>
        window.open(`${this.apiUrl}${data.fileUrl}`, '_blank')
      );
  }
}
