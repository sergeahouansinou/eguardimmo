import { act, renderHook } from '@testing-library/react';
import { renderToString } from 'react-dom/server';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { useCountdown } from './useCountdown';

describe('useCountdown', () => {
  afterEach(() => {
    vi.useRealTimers();
    vi.restoreAllMocks();
  });

  it('ne lit pas l’heure au prérendu quand il n’y a rien à décompter', () => {
    const clock = vi.spyOn(Date, 'now');
    function Probe() {
      return <output>{useCountdown(0)}</output>;
    }

    expect(renderToString(<Probe />)).toBe('<output>0</output>');
    expect(clock).not.toHaveBeenCalled();
  });

  it('décompte dès qu’une durée arrive', () => {
    vi.useFakeTimers();
    const { result, rerender } = renderHook(({ seconds }) => useCountdown(seconds), { initialProps: { seconds: 0 } });

    rerender({ seconds: 60 });
    expect(result.current).toBe(60);

    act(() => { vi.advanceTimersByTime(2000); });
    expect(result.current).toBe(58);
  });
});
