import { chromium } from 'playwright';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const projectRoot = join(__dirname, '..');

const testPages = [
  {
    name: 'Account Management',
    path: 'pages/account-management/account-management.html',
  },
  {
    name: 'Vehicle Registry',
    path: 'pages/vehicle-registry/vehicle-registry.html',
  },
  {
    name: 'Vehicle Management',
    path: 'pages/vehicle-management/vehicle-management.html',
  },
  {
    name: 'Dashboard',
    path: 'pages/dashboard/dashboard.html',
  },
  {
    name: 'Document Management',
    path: 'pages/document-management/document-management.html',
  },
];

const viewports = [
  { width: 360, height: 800, label: '360px (Mobile)' },
  { width: 768, height: 1024, label: '768px (Tablet)' },
  { width: 1024, height: 768, label: '1024px (Desktop)' },
  { width: 1440, height: 900, label: '1440px (Desktop)' },
];

async function testTopbarUserArea() {
  const browser = await chromium.launch();
  const results = [];

  // Set test user in sessionStorage
  const testUser = {
    id: 'USR003',
    displayName: '陳志豪',
    roleName: '業務人員',
    avatarUrl: '../../assets/images/avatar-default.jpg',
  };

  for (const page of testPages) {
    for (const viewport of viewports) {
      const testResult = {
        page: page.name,
        viewport: viewport.label,
        avatarWidth: null,
        avatarHeight: null,
        avatarBorderRadius: null,
        avatarObjectFit: null,
        avatarFlexShrink: null,
        userTextDisplay: null,
        userTextFlexDirection: null,
        nameTextContent: null,
        roleTextContent: null,
        nameElementType: null,
        roleElementType: null,
        userAreaBackgroundColor: null,
        issues: [],
      };

      try {
        const ctx = await browser.newContext({ viewport });
        const page_obj = await ctx.newPage();

        // Set session storage with test user
        await page_obj.addInitScript((user) => {
          sessionStorage.setItem('carErpCurrentUser', JSON.stringify(user));
        }, testUser);

        const url = `file://${join(projectRoot, page.path)}`;
        await page_obj.goto(url, { waitUntil: 'networkidle' });

        // Wait a bit for Current User binding
        await page_obj.waitForTimeout(1000);

        // Find avatar element
        const avatarElement = await page_obj.$('[data-current-user-avatar]');
        if (avatarElement) {
          const styles = await page_obj.evaluate((el) => {
            const computed = window.getComputedStyle(el);
            return {
              width: computed.width,
              height: computed.height,
              borderRadius: computed.borderRadius,
              objectFit: computed.objectFit,
              flexShrink: computed.flexShrink,
              className: el.className,
            };
          }, avatarElement);

          testResult.avatarWidth = styles.width;
          testResult.avatarHeight = styles.height;
          testResult.avatarBorderRadius = styles.borderRadius;
          testResult.avatarObjectFit = styles.objectFit;
          testResult.avatarFlexShrink = styles.flexShrink;

          // Check avatar sizing
          if (styles.width !== styles.height) {
            testResult.issues.push('❌ Avatar width !== height (should be square)');
          }
          if (!styles.width.includes('40px') && !styles.width.includes('40')) {
            testResult.issues.push(`❌ Avatar width is ${styles.width}, expected 40px`);
          }
          if (!styles.borderRadius.includes('50%') && !styles.borderRadius.includes('20px')) {
            testResult.issues.push(`❌ Avatar border-radius is ${styles.borderRadius}, expected 50%`);
          }
          if (styles.objectFit !== 'cover') {
            testResult.issues.push(`❌ Avatar object-fit is ${styles.objectFit}, expected cover`);
          }
        }

        // Find user-text element
        const userTextElement = await page_obj.$('[data-current-user-name]')?.then(el => el?.parentElement);
        if (userTextElement) {
          const styles = await page_obj.evaluate((el) => {
            const computed = window.getComputedStyle(el);
            return {
              display: computed.display,
              flexDirection: computed.flexDirection,
              alignItems: computed.alignItems,
              justifyContent: computed.justifyContent,
              minWidth: computed.minWidth,
            };
          }, userTextElement);

          testResult.userTextDisplay = styles.display;
          testResult.userTextFlexDirection = styles.flexDirection;

          // At 1024px+, should be flex with flex-direction: column
          if (viewport.width >= 1024) {
            if (styles.display !== 'flex') {
              testResult.issues.push(`❌ User text display is ${styles.display}, expected flex at 1024px+`);
            }
            if (styles.flexDirection !== 'column') {
              testResult.issues.push(`❌ User text flex-direction is ${styles.flexDirection}, expected column at 1024px+`);
            }
          }
        }

        // Get Current User data
        const currentUserData = await page_obj.evaluate(() => {
          const el = document.querySelector('[data-current-user-name]');
          return {
            nameText: el?.textContent || '',
            roleText: document.querySelector('[data-current-user-role]')?.textContent || '',
            nameTag: el?.tagName || '',
            roleTag: document.querySelector('[data-current-user-role]')?.tagName || '',
          };
        });

        testResult.nameTextContent = currentUserData.nameText;
        testResult.roleTextContent = currentUserData.roleText;
        testResult.nameElementType = currentUserData.nameTag;
        testResult.roleElementType = currentUserData.roleTag;

        // Verify Current User binding
        if (currentUserData.nameText !== '陳志豪') {
          testResult.issues.push(`❌ Name not bound correctly: "${currentUserData.nameText}" vs "陳志豪"`);
        }
        if (currentUserData.roleText !== '業務人員') {
          testResult.issues.push(`❌ Role not bound correctly: "${currentUserData.roleText}" vs "業務人員"`);
        }

        // Check user area background
        const userAreaElement = await page_obj.$('.erp-topbar-user');
        if (userAreaElement) {
          const bgColor = await page_obj.evaluate((el) => {
            return window.getComputedStyle(el).backgroundColor;
          }, userAreaElement);
          testResult.userAreaBackgroundColor = bgColor;
          if (bgColor !== 'rgba(0, 0, 0, 0)' && bgColor !== 'transparent') {
            testResult.issues.push(`⚠️ User area background is ${bgColor}, expected transparent`);
          }
        }

        if (testResult.issues.length === 0) {
          testResult.issues.push('✅ PASS');
        }
      } catch (error) {
        testResult.issues.push(`❌ Error: ${error.message}`);
      }

      results.push(testResult);
    }
  }

  await browser.close();

  // Print results
  console.log('\n' + '='.repeat(120));
  console.log('TOPBAR USER AREA REGRESSION TEST RESULTS'.padStart(120));
  console.log('='.repeat(120) + '\n');

  // Group by page
  for (const page of testPages) {
    console.log(`\n📄 ${page.name}`);
    console.log('-'.repeat(120));

    const pageResults = results.filter((r) => r.page === page.name);

    for (const result of pageResults) {
      console.log(`  ${result.viewport}`);
      console.log(`    Avatar:        ${result.avatarWidth} × ${result.avatarHeight}, border-radius: ${result.avatarBorderRadius}, object-fit: ${result.avatarObjectFit}`);
      console.log(`    User Text:     display: ${result.userTextDisplay}, flex-direction: ${result.userTextFlexDirection}`);
      console.log(`    Current User:  Name="${result.nameTextContent}" (${result.nameElementType}), Role="${result.roleTextContent}" (${result.roleElementType})`);
      console.log(`    User Area BG:  ${result.userAreaBackgroundColor}`);
      for (const issue of result.issues) {
        console.log(`    ${issue}`);
      }
      console.log();
    }
  }

  // Summary
  const totalTests = results.length;
  const passedTests = results.filter((r) => r.issues.length === 1 && r.issues[0].includes('✅')).length;
  const failedTests = totalTests - passedTests;

  console.log('='.repeat(120));
  console.log(`Summary: ${passedTests}/${totalTests} tests passed, ${failedTests} failed`.padEnd(120));
  console.log('='.repeat(120) + '\n');

  return {
    totalTests,
    passedTests,
    failedTests,
    results,
  };
}

// Run tests
const result = await testTopbarUserArea();
process.exit(result.failedTests > 0 ? 1 : 0);
