/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */
import React from 'react';
import { CornerUpRight, Ban, MapPinOff, Volume2, MoreHorizontal, Loader2 } from 'lucide-react';
import { useMobilityTheme } from './ThemeLayoutWrapper';
import { ROUTE_PROBLEMS, type RouteProblem } from '../services/routeFeedbackApi';

interface Props {
  isRtl: boolean;
  sending: boolean;
  onPick: (p: RouteProblem) => void;
  onClose: () => void;
}

const ICON: Record<RouteProblem, React.ElementType> = { wrong_turn: CornerUpRight, road_closed: Ban, no_road: MapPinOff, voice: Volume2, other: MoreHorizontal };

/** "Report a problem with this route": five large choices, one tap sends. Shown over the map while driving. */
export const RouteProblemSheet: React.FC<Props> = ({ isRtl, sending, onPick, onClose }) => {
  const { t } = useMobilityTheme();
  const label: Record<RouteProblem, string> = { wrong_turn: t.rpWrongTurn, road_closed: t.rpRoadClosed, no_road: t.rpNoRoad, voice: t.rpVoice, other: t.rpOther };
  return (
    <div className="fixed inset-0 z-[60] flex items-end justify-center bg-black/40 anim-fade" onClick={onClose}>
      <div
        role="dialog"
        aria-modal="true"
        aria-labelledby="rp-title"
        dir={isRtl ? 'rtl' : 'ltr'}
        onClick={(e) => e.stopPropagation()}
        className="ui-card w-full max-w-md m-3 p-4 space-y-2 anim-sheet max-h-[85vh] overflow-y-auto"
      >
        <h2 id="rp-title" className="font-display text-lg font-extrabold text-[color:var(--ink)]">{t.rpTitle}</h2>
        {ROUTE_PROBLEMS.map((p) => {
          const Icon = ICON[p];
          return (
            <button key={p} type="button" disabled={sending} onClick={() => onPick(p)} data-testid={`rp-${p}`}
              className="ui-btn ui-btn-soft w-full min-h-12 justify-start gap-3 px-4 text-sm font-bold disabled:opacity-50">
              <Icon className="w-5 h-5 shrink-0" />
              <span className="text-start">{label[p]}</span>
            </button>
          );
        })}
        <p className="ui-sub text-xs pt-1">{t.rpPrivacy}</p>
        <button type="button" onClick={onClose} className="ui-btn w-full h-11 text-sm font-bold flex items-center justify-center gap-2">
          {sending && <Loader2 className="w-4 h-4 animate-spin" />}
          {t.rpCancel}
        </button>
      </div>
    </div>
  );
};
