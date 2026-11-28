import {test} from "node:test";
import assert from "node:assert/strict";
import {activityDays} from "../lib/dashboard.ts";
test("seven consecutive days, crossing month boundary",()=>{const d=activityDays("2026-12-02",[]);assert.equal(d.length,7);assert.equal(d[0].date,"2026-11-26");assert.equal(d[6].date,"2026-12-02")});
test("counts only entries within period by type",()=>{const d=activityDays("2026-12-02",[{date:"2026-11-26",kind:"reservation"},{date:"2026-11-26",kind:"reservation"},{date:"2026-12-02",kind:"class"},{date:"2026-11-25",kind:"class"}]);assert.equal(d[0].reservations,2);assert.equal(d[6].classes,1);assert.equal(d.reduce((n,x)=>n+x.classes+x.reservations,0),3)});
