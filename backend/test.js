// Simple test script to verify backend functionality
const request = require('supertest');
const app = require('./server');

describe('NAS Gateway API', () => {
  test('GET /api/files should return file list', async () => {
    const response = await request(app)
      .get('/api/files')
      .set('Authorization', 'Bearer dummy-token') // Would be a valid token in real test
      .expect(200);

    expect(Array.isArray(response.body)).toBe(true);
  });

  test('POST /api/auth/login should authenticate user', async () => {
    const response = await request(app)
      .post('/api/auth/login')
      .send({
        username: process.env.NAS_USERNAME,
        password: process.env.NAS_PASSWORD
      })
      .expect(200);

    expect(response.body.token).toBeDefined();
    expect(response.body.success).toBe(true);
  });
});