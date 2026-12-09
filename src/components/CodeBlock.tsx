import React, { useState } from 'react';
import { Check, Copy, ExternalLink } from 'lucide-react';
import { tokenizeCodeLine, type CodeTokenKind } from '../utils/workspaceLogic';

const TOKEN_COLORS: Record<CodeTokenKind, string> = {
  plain: 'text-[#E4E1D8]',
  keyword: 'text-[#7CB4E6]',
  type: 'text-[#E3B766]',
  string: 'text-[#8DBE9B]',
  number: 'text-[#D98B80]',
  comment: 'text-[#6F7480] italic',
  annotation: 'text-[#E3B766]/90',
  property: 'text-[#C6C2B8]',
};

export function HighlightedCodeLines({
  code,
  language,
  showLineNumbers = false,
  wrapLines = false,
  fontSize = 13,
}: {
  code: string;
  language: string;
  showLineNumbers?: boolean;
  wrapLines?: boolean;
  fontSize?: number;
}) {
  const lines = code.split('\n');

  return (
    <div
      className="font-code"
      style={{ fontSize: `${fontSize}px`, lineHeight: 1.6 }}
    >
      {lines.map((line, idx) => {
        const tokens = tokenizeCodeLine(line, language);
        return (
          <div
            key={idx}
            className={`flex hover:bg-[#232833]/40 ${
              wrapLines ? 'whitespace-pre-wrap break-words' : 'whitespace-pre'
            }`}
          >
            {showLineNumbers && (
              <span
                aria-hidden="true"
                className="w-11 shrink-0 select-none pr-4 text-right text-[12px] text-[#6F7480] tabular-nums"
              >
                {idx + 1}
              </span>
            )}
            <span className="min-w-0 flex-1">
              {tokens.map((tk, tIdx) => (
                <span key={tIdx} className={TOKEN_COLORS[tk.kind]}>
                  {tk.text}
                </span>
              ))}
              {line.length === 0 && '\u00A0'}
            </span>
          </div>
        );
      })}
    </div>
  );
}

interface WafaCodeBlockProps {
  language: string;
  filePath?: string;
  code: string;
  onOpenInInspector?: (filePath: string) => void;
  onCopied?: (msg: string) => void;
}

export function WafaCodeBlock({
  language,
  filePath,
  code,
  onOpenInInspector,
  onCopied,
}: WafaCodeBlockProps) {
  const [copied, setCopied] = useState(false);

  const handleCopy = () => {
    navigator.clipboard?.writeText(code).catch(() => {});
    setCopied(true);
    onCopied?.(`Copied ${filePath ?? language} snippet`);
    window.setTimeout(() => setCopied(false), 1600);
  };

  return (
    <div className="my-3 overflow-hidden rounded-[10px] border border-[#252A34] bg-[#181B20]">
      <div className="flex items-center justify-between gap-2 border-b border-[#252A34] bg-[#1E222A] px-3 py-1.5">
        <div className="flex items-center gap-2 min-w-0">
          <span className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[#7CB4E6]">
            {language || 'text'}
          </span>
          {filePath && (
            <span className="truncate font-code text-[11px] text-[#A8A59B]">
              {filePath}
            </span>
          )}
        </div>
        <div className="flex items-center gap-1 shrink-0">
          <button
            type="button"
            onClick={handleCopy}
            className="inline-flex items-center gap-1 rounded-[6px] px-2 py-1 text-[11px] font-medium text-[#A8A59B] transition-colors hover:bg-[#232833] hover:text-[#E4E1D8]"
          >
            {copied ? (
              <>
                <Check className="h-3.5 w-3.5 text-[#8DBE9B]" strokeWidth={1.5} />
                <span className="text-[#8DBE9B]">Copied</span>
              </>
            ) : (
              <>
                <Copy className="h-3.5 w-3.5" strokeWidth={1.5} />
                <span>Copy</span>
              </>
            )}
          </button>

          {filePath && onOpenInInspector && (
            <button
              type="button"
              onClick={() => onOpenInInspector(filePath)}
              className="inline-flex items-center gap-1 rounded-[6px] px-2 py-1 text-[11px] font-medium text-[#7CB4E6] transition-colors hover:bg-[#7CB4E6]/14"
            >
              <ExternalLink className="h-3.5 w-3.5" strokeWidth={1.5} />
              <span>Open in Inspector</span>
            </button>
          )}
        </div>
      </div>

      <div className="overflow-x-auto px-3.5 py-3">
        <HighlightedCodeLines code={code} language={language} />
      </div>
    </div>
  );
}
