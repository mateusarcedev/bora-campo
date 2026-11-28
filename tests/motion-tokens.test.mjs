import {test} from "node:test";import assert from "node:assert/strict";import {motionDuration,motionEase,motionTransition} from "../lib/motion-tokens.ts";
test("semantic durations remain short",()=>{assert.equal(motionDuration.feedback,.12);assert.equal(motionDuration.state,.18);assert.equal(motionDuration.overlay,.22);assert.deepEqual(motionEase,[.2,.8,.2,1])});
test("reduced motion disables durations",()=>{for(const k of Object.keys(motionDuration))assert.equal(motionTransition(true,k).duration,0);assert.equal(motionTransition(false,"feedback").duration,.12)});
