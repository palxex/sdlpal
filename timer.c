/* -*- mode: c; tab-width: 4; c-basic-offset: 4; c-file-style: "linux" -*- */
//
// Copyright (c) 2011-2026, SDLPAL development team.
// All rights reserved.
//
// This file is part of SDLPAL.
//
// SDLPAL is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License version 3
// as published by the Free Software Foundation.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.
//
// timer.c: Unified periodic timer implementation.
//          DJGPP uses vclock IRQ0 hooks; other platforms use SDL timers.
//

#include "timer.h"
#include "util.h"

#ifdef __DJGPP__
#  if SDL_VERSION_ATLEAST(3,0,0)
#    include "vclock.h"
#  else
#    include <vclock.h>
#  endif
#endif

#define TIMER_MAX_SLOTS 16

typedef struct tagTIMER_SLOT
{
   TIMER_CALLBACK callback;
   void          *userdata;
   Uint32         interval_ms;
   SDL_TimerID    sdl_timer;
#ifdef __DJGPP__
   BOOL           use_vhook;
#endif
   BOOL           in_use;
} TIMER_SLOT;

static TIMER_SLOT g_timers[TIMER_MAX_SLOTS];

/*
 * vhook_unregister() matches by function pointer, so each slot needs its own
 * distinct trampoline. The callback is invoked in the vclock ISR context with
 * the exact cadence that vhook_register() computed from the PIT frequency.
 */
#ifdef __DJGPP__
static void TIMER_VHookTrampoline0(void *ud) { g_timers[0].callback(ud); }
static void TIMER_VHookTrampoline1(void *ud) { g_timers[1].callback(ud); }
static void TIMER_VHookTrampoline2(void *ud) { g_timers[2].callback(ud); }
static void TIMER_VHookTrampoline3(void *ud) { g_timers[3].callback(ud); }
static void TIMER_VHookTrampoline4(void *ud) { g_timers[4].callback(ud); }
static void TIMER_VHookTrampoline5(void *ud) { g_timers[5].callback(ud); }
static void TIMER_VHookTrampoline6(void *ud) { g_timers[6].callback(ud); }
static void TIMER_VHookTrampoline7(void *ud) { g_timers[7].callback(ud); }
static void TIMER_VHookTrampoline8(void *ud) { g_timers[8].callback(ud); }
static void TIMER_VHookTrampoline9(void *ud) { g_timers[9].callback(ud); }
static void TIMER_VHookTrampoline10(void *ud) { g_timers[10].callback(ud); }
static void TIMER_VHookTrampoline11(void *ud) { g_timers[11].callback(ud); }
static void TIMER_VHookTrampoline12(void *ud) { g_timers[12].callback(ud); }
static void TIMER_VHookTrampoline13(void *ud) { g_timers[13].callback(ud); }
static void TIMER_VHookTrampoline14(void *ud) { g_timers[14].callback(ud); }
static void TIMER_VHookTrampoline15(void *ud) { g_timers[15].callback(ud); }

static const vhook_fn g_vhook_trampolines[TIMER_MAX_SLOTS] = {
   TIMER_VHookTrampoline0,  TIMER_VHookTrampoline1,  TIMER_VHookTrampoline2,
   TIMER_VHookTrampoline3,  TIMER_VHookTrampoline4,  TIMER_VHookTrampoline5,
   TIMER_VHookTrampoline6,  TIMER_VHookTrampoline7,  TIMER_VHookTrampoline8,
   TIMER_VHookTrampoline9,  TIMER_VHookTrampoline10, TIMER_VHookTrampoline11,
   TIMER_VHookTrampoline12, TIMER_VHookTrampoline13, TIMER_VHookTrampoline14,
   TIMER_VHookTrampoline15
};
#endif

/*
 * On DOS the SDL timer is also the fallback backend when vclock is not
 * installed (AIL/32 owns IRQ0); on other platforms it is the only backend.
 */
#if SDL_VERSION_ATLEAST(3,0,0)
static Uint32 SDLCALL TIMER_SDLDispatch(void *userdata, SDL_TimerID timerID, Uint32 interval)
{
   TIMER_SLOT *slot = (TIMER_SLOT *)userdata;

   (void)timerID;

   if (slot->in_use && slot->callback)
      slot->callback(slot->userdata);

   return interval;
}
#elif SDL_VERSION_ATLEAST(2,0,0)
static Uint32 SDLCALL TIMER_SDLDispatch(Uint32 interval, void *userdata)
{
   TIMER_SLOT *slot = (TIMER_SLOT *)userdata;

   if (slot->in_use && slot->callback)
      slot->callback(slot->userdata);

   return interval;
}
#endif

TIMER_ID
TIMER_AddTimer(
   Uint16         hz,
   TIMER_CALLBACK callback,
   void          *userdata
)
{
   int i;
   TIMER_SLOT *slot;

   if (hz == 0 || callback == NULL)
      return NULL;

   for (i = 0; i < TIMER_MAX_SLOTS; i++)
   {
      if (!g_timers[i].in_use)
         break;
   }
   if (i >= TIMER_MAX_SLOTS)
      return NULL;

   slot = &g_timers[i];
   slot->callback = callback;
   slot->userdata = userdata;
   slot->interval_ms = 1000U / (Uint32)hz;
   if (slot->interval_ms == 0)
      slot->interval_ms = 1;
   slot->in_use = TRUE;

#ifdef __DJGPP__
   slot->sdl_timer = 0;
   slot->use_vhook = vclock_is_installed() ? TRUE : FALSE;
   if (slot->use_vhook)
   {
      if (vhook_register(g_vhook_trampolines[i], hz, userdata) != 0)
      {
         slot->in_use = FALSE;
         return NULL;
      }
   }
   else
   {
      //
      // AIL/32 owns IRQ0 (vclock_setup was skipped), so vhook callbacks
      // would never fire. Fall back to the SDL timer: less precise, but
      // periodic work keeps running.
      //
      static BOOL g_fVClockFallbackWarned = FALSE;
      if (!g_fVClockFallbackWarned)
      {
         UTIL_LogOutput(LOGLEVEL_WARNING,
            "[TIMER] vclock not installed (AIL/32 owns IRQ0?); falling back to SDL timers.\n");
         g_fVClockFallbackWarned = TRUE;
      }
#if SDL_VERSION_ATLEAST(2,0,0)
      slot->sdl_timer = SDL_AddTimer(slot->interval_ms, TIMER_SDLDispatch, slot);
      if (!slot->sdl_timer)
      {
         slot->in_use = FALSE;
         return NULL;
      }
#else
      slot->in_use = FALSE;
      return NULL;
#endif
   }
#else
#if SDL_VERSION_ATLEAST(2,0,0)
   slot->sdl_timer = SDL_AddTimer(slot->interval_ms, TIMER_SDLDispatch, slot);
   if (!slot->sdl_timer)
   {
      slot->in_use = FALSE;
      return NULL;
   }
#else
   //
   // SDL 1.2 has no parametrized periodic timer (SDL_SetTimer takes a single
   // global callback and forbids calling SDL from it); leave cycling off.
   //
   slot->in_use = FALSE;
   return NULL;
#endif
#endif

   return slot;
}

void
TIMER_RemoveTimer(
   TIMER_ID       id
)
{
   TIMER_SLOT *slot = (TIMER_SLOT *)id;
   int i = (int)(slot - g_timers);

   if (slot == NULL || !slot->in_use || i < 0 || i >= TIMER_MAX_SLOTS)
      return;

#ifdef __DJGPP__
   if (slot->use_vhook)
      vhook_unregister(g_vhook_trampolines[i]);
   else if (slot->sdl_timer)
      SDL_RemoveTimer(slot->sdl_timer);
   slot->sdl_timer = 0;
#else
   SDL_RemoveTimer(slot->sdl_timer);
   slot->sdl_timer = 0;
#endif
   slot->in_use = FALSE;
   slot->callback = NULL;
   slot->userdata = NULL;
}
