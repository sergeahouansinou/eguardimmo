import { act, renderHook } from '@testing-library/react';
import { afterEach, describe, expect, it } from 'vitest';
import { useStoredList, useStoredValue } from './storedValue';

afterEach(() => { window.localStorage.clear(); });

describe('useStoredValue', () => {
  it('renvoie la valeur par défaut puis la valeur mémorisée', () => {
    const { result } = renderHook(() => useStoredValue('eg-test', ['a', 'b'] as const, 'a'));
    expect(result.current[0]).toBe('a');
    act(() => { result.current[1]('b'); });
    expect(result.current[0]).toBe('b');
    expect(window.localStorage.getItem('eg-test')).toBe('b');
  });

  it('ignore une valeur stockée hors de la liste autorisée', () => {
    window.localStorage.setItem('eg-test', 'x');
    const { result } = renderHook(() => useStoredValue('eg-test', ['a', 'b'] as const, 'a'));
    expect(result.current[0]).toBe('a');
  });
});

describe('useStoredList', () => {
  const allowed = ['a', 'b', 'c'];

  it('mémorise la liste sans doublon et dans l’ordre donné', () => {
    const { result } = renderHook(() => useStoredList('eg-liste', allowed, 2));
    expect(result.current[0]).toEqual([]);
    act(() => { result.current[1](['b', 'a', 'b', 'c']); });
    expect(result.current[0]).toEqual(['b', 'a']);
    expect(window.localStorage.getItem('eg-liste')).toBe('["b","a"]');
  });

  it('écarte les identifiants inconnus et une valeur stockée illisible', () => {
    window.localStorage.setItem('eg-liste', '["x","c",3,"a"]');
    const { result, rerender } = renderHook(() => useStoredList('eg-liste', allowed, 5));
    expect(result.current[0]).toEqual(['c', 'a']);
    window.localStorage.setItem('eg-liste', '{pas du json');
    rerender();
    expect(result.current[0]).toEqual([]);
  });
});
