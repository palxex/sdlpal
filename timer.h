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
// timer.h: Unified periodic timer interface.
//          On DJGPP/DOS this is backed by the vclock IRQ0 hook; on other
//          platforms by SDL_AddTimer.
//

#ifndef TIMER_H
#define TIMER_H

#include "common.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef void (*TIMER_CALLBACK)(void *userdata);
typedef void *TIMER_ID;

/* Register a periodic callback at hz calls per second. Returns a handle or NULL. */
TIMER_ID TIMER_AddTimer(Uint16 hz, TIMER_CALLBACK callback, void *userdata);

/* Cancel a timer registered with TIMER_AddTimer. */
void TIMER_RemoveTimer(TIMER_ID id);

#ifdef __cplusplus
}
#endif

#endif  /* TIMER_H */
