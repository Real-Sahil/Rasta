/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */
import { authed } from './incidentsApi';

export type RouteProblem = 'wrong_turn' | 'road_closed' | 'no_road' | 'voice' | 'other';
export const ROUTE_PROBLEMS: RouteProblem[] = ['wrong_turn', 'road_closed', 'no_road', 'voice', 'other'];

export interface RouteFeedback { problem: RouteProblem; lat: number; lng: number; step: string | null; source: 'network' | 'estimate' }

/** Builds the request body: the point is rounded to 3 decimals (~100 m) here, and the server refuses anything finer. */
export function routeFeedbackBody(f: RouteFeedback) {
  const r3 = (x: number) => Math.round(x * 1000) / 1000;
  const step = f.step?.trim().slice(0, 80) || null;
  return { problem: f.problem, lat: r3(f.lat), lng: r3(f.lng), road: step, source: f.source === 'estimate' ? 'estimate' : 'osrm', platform: 'web' };
}

export const sendRouteFeedback = async (f: RouteFeedback): Promise<void> => void (await authed('route_feedback', routeFeedbackBody(f)));
