import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, doc, getDoc, getDocs, limit, query, serverTimestamp, setDoc, updateDoc, where,
} from 'firebase/firestore';
import { ref, uploadBytes, getBytes } from 'firebase/storage';

const projectId = 'demo-wain-admin-registry';
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
  throw new Error('Run with the isolated Firebase emulators; never target production.');
}
let env;
const profile = (accountType, phone = '+9647000000000') => ({ accountType, phone });
const restaurant = (status, ownerUid) => ({ status, ownerUid, featured: false, name: 'Test listing' });
const phoneClaims = (phone = '+9647000000000') => ({
  phone_number: phone, firebase: { sign_in_provider: 'phone', identities: { phone: [phone] } },
});
const googleClaims = (email, email_verified = true, provider = 'google.com') => ({
  email, email_verified, firebase: { sign_in_provider: provider, identities: { email: [email] } },
});
const anon = () => env.authenticatedContext('legacy', {firebase: {sign_in_provider: 'anonymous', identities: {}}});
const admin = () => env.authenticatedContext('registry-admin', googleClaims('Verified.Admin@example.test'));
const ordinary = () => env.authenticatedContext('ordinary', phoneClaims());
const owner = () => env.authenticatedContext('owner', phoneClaims());

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') },
    storage: { rules: readFileSync(new URL('../storage.rules', import.meta.url), 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.clearStorage();
  await env.withSecurityRulesDisabled(async context => {
    const db = context.firestore();
    await Promise.all([
      setDoc(doc(db, 'users/legacy'), profile('admin')),
      setDoc(doc(db, 'users/ordinary'), profile('visitor')),
      setDoc(doc(db, 'users/owner'), profile('owner')),
      setDoc(doc(db, 'adminEmails/verified.admin@example.test'), {active: true}),
      setDoc(doc(db, 'adminEmails/inactive.admin@example.test'), {active: false}),
      setDoc(doc(db, 'restaurants/public-one'), restaurant('published', 'owner')),
      setDoc(doc(db, 'restaurants/owner-pending'), restaurant('pending', 'owner')),
      setDoc(doc(db, 'restaurants/legacy-test'), restaurant('pending', 'legacy')),
      setDoc(doc(db, 'settings/app'), {freeMonths: 6}),
    ]);
  });
});
after(async () => { if (env) await env.cleanup(); });

test('public can query published restaurants only; pending rows are not public', async () => {
  const db = env.unauthenticatedContext().firestore();
  const result = await assertSucceeds(getDocs(query(collection(db, 'restaurants'), where('status', '==', 'published'))));
  assert.equal(result.size, 1);
  await assertSucceeds(getDoc(doc(db, 'restaurants/public-one')));
  await assertFails(getDoc(doc(db, 'restaurants/owner-pending')));
  await assertFails(getDocs(collection(db, 'restaurants')));
});

test('legacy anonymous cannot create, modify, or read pending listings', async () => {
  const db = anon().firestore();
  await assertFails(getDoc(doc(db, 'restaurants/legacy-test')));
  await assertFails(updateDoc(doc(db, 'users/legacy'), {favoriteRestaurants: ['public-one']}));
  await assertFails(setDoc(doc(db, 'restaurants/new-legacy'), restaurant('pending', 'legacy')));
  await assertFails(updateDoc(doc(db, 'restaurants/legacy-test'), {status: 'published'}));
  await assertFails(setDoc(doc(db, 'restaurants/public-one/ratings/legacy'), {stars: 5}));
  await assertFails(setDoc(doc(db, 'adminMessages/legacy'), {fromUid: 'legacy', text: 'test'}));
});

test('linking/verifying an identity cannot promote a legacy self-assigned admin', async () => {
  const verifiedPhone = env.authenticatedContext('legacy', phoneClaims()).firestore();
  const unlistedGoogle = env.authenticatedContext('legacy', googleClaims('legacy@example.test')).firestore();
  for (const db of [verifiedPhone, unlistedGoogle]) {
    await assertFails(updateDoc(doc(db, 'restaurants/legacy-test'), {status: 'published'}));
    await assertFails(updateDoc(doc(db, 'settings/app'), {freeMonths: 0}));
    await assertFails(setDoc(doc(db, 'adminEmails/legacy@example.test'), {active: true}));
  }
});

test('ordinary phone users cannot elevate role, register admin, or self-publish', async () => {
  const db = ordinary().firestore();
  const fresh = env.authenticatedContext('new-phone', phoneClaims()).firestore();
  await assertSucceeds(updateDoc(doc(db, 'users/ordinary'), {favoriteRestaurants: ['public-one']}));
  await assertFails(updateDoc(doc(db, 'users/ordinary'), {accountType: 'admin'}));
  await assertFails(setDoc(doc(fresh, 'users/new-phone'), profile('admin')));
  await assertSucceeds(setDoc(doc(fresh, 'users/new-phone'), profile('visitor')));
  await assertFails(setDoc(doc(db, 'restaurants/ordinary-new'), restaurant('pending', 'ordinary')));
  const ownerDb = owner().firestore();
  await assertSucceeds(setDoc(doc(ownerDb, 'restaurants/new-owner'), restaurant('pending', 'owner')));
  await assertSucceeds(getDoc(doc(ownerDb, 'restaurants/owner-pending')));
  await assertFails(setDoc(doc(ownerDb, 'restaurants/new-public'), restaurant('published', 'owner')));
  await assertFails(updateDoc(doc(ownerDb, 'restaurants/owner-pending'), {status: 'published'}));
});

test('verified Google registry admin has authority without phone/profile', async () => {
  const db = admin().firestore();
  const own = await assertSucceeds(getDoc(doc(db, 'adminEmails/verified.admin@example.test')));
  assert.equal(own.data().active, true);
  await assertSucceeds(getDoc(doc(db, 'restaurants/owner-pending')));
  await assertSucceeds(updateDoc(doc(db, 'restaurants/owner-pending'), {status: 'published'}));
  await assertSucceeds(updateDoc(doc(db, 'settings/app'), {freeMonths: 7}));
  await assertFails(getDoc(doc(db, 'adminEmails/inactive.admin@example.test')));
  await assertFails(getDocs(collection(db, 'adminEmails')));
  await assertFails(updateDoc(doc(db, 'adminEmails/verified.admin@example.test'), {active: false}));
  await assertFails(setDoc(doc(db, 'adminEmails/another@example.test'), {active: true}));
});

test('matching email alone is insufficient without verified Google sign-in and active registry', async () => {
  for (const [uid, claims] of [
    ['unverified', googleClaims('verified.admin@example.test', false)],
    ['password', googleClaims('verified.admin@example.test', true, 'password')],
    ['inactive', googleClaims('inactive.admin@example.test')],
    ['unknown', googleClaims('unknown@example.test')],
  ]) {
    const db = env.authenticatedContext(uid, claims).firestore();
    await assertFails(updateDoc(doc(db, 'settings/app'), {freeMonths: 0}));
    await assertFails(getDoc(doc(db, 'restaurants/owner-pending')));
  }
});

test('image writes are limited to verified phone users and registered Google admins at their own UID paths', async () => {
  const bytes = new Uint8Array([0xff, 0xd8, 0xff]);
  const image = {contentType: 'image/jpeg'};
  const storage = admin().storage();
  await assertSucceeds(uploadBytes(ref(storage, 'restaurants/registry-admin/image.jpg'), bytes, image));
  await assertFails(uploadBytes(ref(storage, 'restaurants/ordinary/image.jpg'), bytes, image));
  await assertSucceeds(uploadBytes(ref(ordinary().storage(), 'restaurants/ordinary/image.jpg'), bytes, image));
  await assertFails(uploadBytes(ref(anon().storage(), 'restaurants/legacy/image.jpg'), bytes, image));
  const unknown = env.authenticatedContext('unknown', googleClaims('unknown@example.test')).storage();
  await assertFails(uploadBytes(ref(unknown, 'restaurants/unknown/image.jpg'), bytes, image));
});

test('account-deletion request is visible to the verified requester and admin only', async () => {
  const db = ordinary().firestore(), other = owner().firestore(), adminDb = admin().firestore();
  const ref = doc(collection(db,'adminMessages'));
  const id = ref.id;
  const own = query(collection(db,'adminMessages'),where('fromUid','==','ordinary'),where('fromType','==','طلب حذف الحساب'),limit(1));
  assert.equal((await assertSucceeds(getDocs(own))).size,0);
  await assertSucceeds(setDoc(ref,{fromUid:'ordinary',fromType:'طلب حذف الحساب',phone:'+9647000000000',text:'طلب تجريبي',read:false,createdAt:serverTimestamp()}));
  assert.equal((await assertSucceeds(getDocs(own))).size,1);
  await assertSucceeds(getDoc(doc(adminDb,'adminMessages',id)));
  await assertFails(getDoc(doc(other,'adminMessages',id)));
  await assertFails(setDoc(ref,{fromUid:'ordinary',text:'duplicate'}));
  await assertFails(setDoc(doc(other,'adminMessages','fake'),{fromUid:'ordinary',text:'forged'}));
  await assertFails(setDoc(doc(env.unauthenticatedContext().firestore(),'adminMessages','guest'),{fromUid:'ordinary',text:'forged'}));
  await assertSucceeds(updateDoc(doc(adminDb,'adminMessages',id),{read:true,replyText:'تم استلام الطلب'}));
});

test('experience aspects validate all six scores and keep ratings owner-scoped', async () => {
  const db = ordinary().firestore();
  const own = doc(db, 'restaurants/public-one/ratings/ordinary');
  const aspects = {food:5,clean:4,service:4,price:3,mood:5,family:4};
  await assertSucceeds(setDoc(own,{stars:4,aspects}));
  await assertFails(setDoc(own,{stars:4,aspects:{...aspects,food:6}}));
  await assertFails(setDoc(own,{stars:4,aspects:{...aspects,privateData:'hidden'}}));
  await assertFails(setDoc(own,{stars:4,aspects:{food:5}}));
  await assertFails(setDoc(doc(db,'restaurants/public-one/ratings/owner'),{stars:4,aspects}));
  await assertSucceeds(setDoc(own,{stars:3})); // legacy client compatibility
});

test('visitor photos are private staging, immutable and admin approved', async () => {
  const db=ordinary().firestore(); const p='experiencePhotos/photo1';
  await assertSucceeds(setDoc(doc(db,p),{restaurantId:'public-one',uid:'ordinary',status:'pending',ready:false,createdAt:serverTimestamp()}));
  await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(),p)));
  await assertFails(updateDoc(doc(db,p),{status:'approved'}));
  const img=ref(ordinary().storage(),'experiencePhotos/photo1/image');
  const bytes=new Uint8Array([255,216,255,1,2,3]);
  await assertSucceeds(uploadBytes(img,bytes,{contentType:'image/jpeg'}));
  await assertFails(getBytes(ref(env.unauthenticatedContext().storage(),'experiencePhotos/photo1/image')));
  await assertSucceeds(getBytes(ref(admin().storage(),'experiencePhotos/photo1/image')));
  await assertFails(uploadBytes(img,bytes,{contentType:'image/jpeg'}));
  await assertFails(uploadBytes(ref(owner().storage(),'experiencePhotos/photo1/image'),bytes,{contentType:'image/jpeg'}));
  await assertSucceeds(updateDoc(doc(db,p),{ready:true}));
  await assertFails(uploadBytes(img,bytes,{contentType:'image/jpeg'}));
  await assertSucceeds(updateDoc(doc(admin().firestore(),p),{status:'approved'}));
  await assertSucceeds(getDoc(doc(env.unauthenticatedContext().firestore(),p)));
  await assertSucceeds(getBytes(ref(env.unauthenticatedContext().storage(),'experiencePhotos/photo1/image')));
  await assertFails(updateDoc(doc(db,p),{ready:false}));
});

 test('outing lists are private to the verified account', async () => {
  const db=ordinary().firestore();
  await assertSucceeds(updateDoc(doc(db,'users/ordinary'),{'outingLists.want':['public-one']}));
  await assertFails(getDoc(doc(owner().firestore(),'users/ordinary')));
  await assertFails(updateDoc(doc(owner().firestore(),'users/ordinary'),{'outingLists.want':[]}));
});
