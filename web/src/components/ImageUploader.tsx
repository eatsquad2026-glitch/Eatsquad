'use client';

import React, { useRef, useState } from 'react';
import { Upload, Trash2, Loader2, ImageIcon } from 'lucide-react';
import { apiFetch } from '@/lib/client-api';

interface ImageUploaderProps {
  value: string;
  onChange: (url: string) => void;
  folder?: string;
  label?: string;
}

export function ImageUploader({
  value,
  onChange,
  folder = 'eatsquad',
  label = 'Upload Image',
}: ImageUploaderProps) {
  const inputRef = useRef<HTMLInputElement | null>(null);
  const [uploading, setUploading] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  const handleSelectFile = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;

    setUploadError(null);
    setUploading(true);
    try {
      const form = new FormData();
      form.append('file', file);
      form.append('folder', folder);

      const res = await apiFetch<{ url: string }>('/api/upload', {
        method: 'POST',
        body: form,
      });
      onChange(res.url);
    } catch (err) {
      setUploadError(err instanceof Error ? err.message : 'Upload failed');
    } finally {
      setUploading(false);
      if (inputRef.current) {
        inputRef.current.value = '';
      }
    }
  };

  return (
    <div className="space-y-1.5">
      <input
        ref={inputRef}
        type="file"
        accept="image/png,image/jpeg,image/webp,image/gif"
        onChange={handleSelectFile}
        className="hidden"
      />

      <div className="flex flex-col gap-3 rounded-xl border border-dashed border-slate-300 bg-slate-50/70 p-3 sm:flex-row sm:items-center">
        <div className="flex min-w-0 flex-1 items-center gap-3">
          {value ? (
            /* eslint-disable-next-line @next/next/no-img-element */
            <img
              src={value}
              alt="Uploaded preview"
              className="h-12 w-12 shrink-0 rounded-lg border border-slate-200 bg-white object-cover shadow-2xs sm:h-14 sm:w-14"
            />
          ) : (
            <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-lg border border-slate-200 bg-white text-slate-400 sm:h-14 sm:w-14">
              <ImageIcon className="h-5 w-5 sm:h-6 sm:w-6" />
            </div>
          )}

          <div className="min-w-0 flex-1">
            <div className="truncate text-xs font-semibold text-slate-700">
              {value ? 'Image uploaded to Cloudinary' : 'No image selected'}
            </div>
            <div className="mt-0.5 text-[11px] text-slate-500">
              JPG, PNG, or WEBP · Max 8 MB
            </div>
          </div>
        </div>

        <div className="flex shrink-0 items-center gap-2">
          <button
            type="button"
            disabled={uploading}
            onClick={() => inputRef.current?.click()}
            className="inline-flex flex-1 items-center justify-center gap-1.5 rounded-lg border border-slate-300 bg-white px-3 py-2 text-xs font-semibold text-slate-700 shadow-2xs transition hover:bg-slate-50 disabled:opacity-60 sm:flex-initial sm:py-1.5"
          >
            {uploading ? (
              <>
                <Loader2 className="h-3.5 w-3.5 animate-spin text-amber-600" />
                Uploading...
              </>
            ) : (
              <>
                <Upload className="h-3.5 w-3.5 text-slate-500" />
                {value ? 'Change' : label}
              </>
            )}
          </button>

          {value && (
            <button
              type="button"
              onClick={() => onChange('')}
              aria-label="Remove image"
              className="inline-flex items-center justify-center rounded-lg border border-rose-200 bg-rose-50 p-2 text-rose-600 transition hover:bg-rose-100 sm:p-1.5"
            >
              <Trash2 className="h-3.5 w-3.5" />
            </button>
          )}
        </div>
      </div>

      {uploadError && (
        <p className="text-xs font-medium text-rose-600">{uploadError}</p>
      )}
    </div>
  );
}
