import {defineConfig} from "@playwright/test";
export default defineConfig({testDir:"./tests/browser",timeout:60000,retries:0,workers:1,use:{baseURL:"http://127.0.0.1:3000",headless:true,trace:"retain-on-failure"},webServer:{command:"npm run dev -- --hostname 127.0.0.1",url:"http://127.0.0.1:3000/demo",timeout:120000,reuseExistingServer:false}});
