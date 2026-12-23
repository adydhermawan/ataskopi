/**
 * @jest-environment node
 */
import { NextRequest } from 'next/server';
import { getCurrentUser } from '@/lib/auth-utils';
import { POST, DELETE } from '@/app/api/upload/route';

const upload = jest.fn().mockResolvedValue({ data: {}, error: null });
const remove = jest.fn().mockResolvedValue({ error: null });

jest.mock('@supabase/supabase-js', () => ({
    createClient: () => ({
        storage: {
            from: () => ({
                upload: (...args: unknown[]) => upload(...args),
                remove: (...args: unknown[]) => remove(...args),
                getPublicUrl: () => ({ data: { publicUrl: 'https://example.test/a.jpg' } }),
            }),
        },
    }),
}));

jest.mock('@/lib/auth-utils', () => ({
    ...jest.requireActual('@/lib/auth-utils'),
    getCurrentUser: jest.fn(),
}));

jest.mock('next/headers', () => ({ cookies: jest.fn() }));

const url = 'http://localhost/api/upload';
const postRequest = () => {
    const form = new FormData();
    form.append('file', new File(['x'], 'a.jpg', { type: 'image/jpeg' }));
    return new NextRequest(url, { method: 'POST', body: form });
};
const deleteRequest = () => new NextRequest(`${url}?url=https://example.test/a.jpg`, { method: 'DELETE' });

const asRole = (role: string | null) =>
    (getCurrentUser as jest.Mock).mockResolvedValue(role && { id: '1', phone: '0', name: 'x', role });

describe('/api/upload auth', () => {
    beforeEach(() => jest.clearAllMocks());

    it.each([
        [null, 401],
        ['customer', 403],
        ['kasir', 403],
    ])('rejects %s with %i without touching storage', async (role, status) => {
        asRole(role);
        expect((await POST(postRequest())).status).toBe(status);
        expect((await DELETE(deleteRequest())).status).toBe(status);
        expect(upload).not.toHaveBeenCalled();
        expect(remove).not.toHaveBeenCalled();
    });

    it.each(['admin', 'owner'])('allows %s', async (role) => {
        asRole(role);
        expect((await POST(postRequest())).status).toBe(200);
        expect((await DELETE(deleteRequest())).status).toBe(200);
        expect(upload).toHaveBeenCalledTimes(1);
        expect(remove).toHaveBeenCalledTimes(1);
    });
});
