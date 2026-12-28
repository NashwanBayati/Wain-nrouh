import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection, doc, getDoc, getDocs, getCountFromServer, deleteDoc, writeBatch, limit, query, serverTimestamp, setDoc, updateDoc, where,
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

test('new detailed ratings survive legacy Android overall-star replacement', async () => {
  const db = ordinary().firestore();
  const own = doc(db, 'restaurants/public-one/ratings/ordinary');
  const detailed = doc(db, 'restaurants/public-one/experienceRatings/ordinary');
  const aspects = {food:5,clean:4,service:4,price:3,mood:5,family:4};
  // New web performs both writes in a single batch; the old app uses setDoc only on ratings.
  const batch=writeBatch(db);
  batch.set(own,{stars:4,createdAt:serverTimestamp()});
  batch.set(detailed,{aspects,createdAt:serverTimestamp()});
  await assertSucceeds(batch.commit());
  await assertFails(setDoc(detailed,{aspects:{...aspects,food:6},createdAt:serverTimestamp()}));
  await assertFails(setDoc(detailed,{aspects:{...aspects,privateData:'hidden'},createdAt:serverTimestamp()}));
  await assertFails(setDoc(detailed,{aspects:{food:5},createdAt:serverTimestamp()}));
  await assertFails(setDoc(doc(db,'restaurants/public-one/experienceRatings/owner'),{aspects,createdAt:serverTimestamp()}));
  await assertSucceeds(setDoc(own,{stars:3,createdAt:serverTimestamp()}));
  assert.deepEqual((await assertSucceeds(getDoc(detailed))).data().aspects,aspects);
  assert.equal((await assertSucceeds(getDoc(own))).data().stars,3);
  await assertSucceeds(setDoc(own,{stars:5,createdAt:serverTimestamp()}));
  assert.deepEqual((await assertSucceeds(getDoc(detailed))).data().aspects,aspects);
});

test('visitor photos publish directly after upload, staging is private and bytes immutable', async () => {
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
  await assertSucceeds(updateDoc(doc(db,p),{ready:true,status:'approved'}));
  await assertFails(uploadBytes(img,bytes,{contentType:'image/jpeg'}));
  await assertSucceeds(getDoc(doc(env.unauthenticatedContext().firestore(),p)));
  await assertSucceeds(getBytes(ref(env.unauthenticatedContext().storage(),'experiencePhotos/photo1/image')));
  await assertFails(updateDoc(doc(db,p),{ready:false}));
  const guest=env.unauthenticatedContext().firestore();
  await assertSucceeds(getDocs(query(collection(guest,'experiencePhotos'),where('restaurantId','==','public-one'),where('status','==','approved'))));
  await assertSucceeds(updateDoc(doc(admin().firestore(),'restaurants/public-one'),{status:'removed'}));
  await assertFails(getDoc(doc(guest,p)));
  await assertFails(getBytes(ref(env.unauthenticatedContext().storage(),'experiencePhotos/photo1/image')));
});

 test('outing lists are private to the verified account', async () => {
  const db=ordinary().firestore();
  await assertSucceeds(updateDoc(doc(db,'users/ordinary'),{'outingLists.want':['public-one']}));
  await assertFails(getDoc(doc(owner().firestore(),'users/ordinary')));
  await assertFails(updateDoc(doc(owner().firestore(),'users/ordinary'),{'outingLists.want':[]}));
});

 test('admin server ban prevents contributions across clients, permits appeal and unban',async()=>{
   const ad=admin().firestore(), db=owner().firestore(), v=ordinary().firestore();
   const marker=doc(ad,'bannedUsers/owner');
   await assertFails(setDoc(doc(v,'bannedUsers/owner'),{reason:'forged',byUid:'ordinary',createdAt:serverTimestamp()}));
   await assertSucceeds(setDoc(marker,{reason:'test ban',byUid:'registry-admin',createdAt:serverTimestamp()}));
   await assertSucceeds(getDoc(doc(db,'bannedUsers/owner')));
   await assertFails(getDoc(doc(v,'bannedUsers/owner')));
   await assertFails(deleteDoc(doc(db,'bannedUsers/owner')));
   await assertFails(setDoc(doc(db,'restaurants/ban-new'),restaurant('pending','owner')));
   await assertFails(setDoc(doc(db,'restaurants/public-one/comments/banned'),{uid:'owner',text:'blocked'}));
   await assertFails(setDoc(doc(db,'restaurants/public-one/ratings/owner'),{stars:5}));
   await assertFails(setDoc(doc(db,'restaurants/public-one/experienceRatings/owner'),{aspects:{food:5,clean:5,service:5,price:5,mood:5,family:5},createdAt:serverTimestamp()}));
   await assertFails(setDoc(doc(db,'restaurants/public-one/likes/owner'),{createdAt:serverTimestamp()}));
   await assertFails(setDoc(doc(db,'experiencePhotos/banned'),{restaurantId:'public-one',uid:'owner',status:'pending',ready:false,createdAt:serverTimestamp()}));
   await assertFails(uploadBytes(ref(owner().storage(),'restaurants/owner/banned.jpg'),new Uint8Array([255,216,255]),{contentType:'image/jpeg'}));
   await assertSucceeds(setDoc(doc(db,'adminMessages/appeal'),{fromUid:'owner',text:'appeal',fromType:'دعم'}));
   await assertSucceeds(deleteDoc(marker));
   await assertSucceeds(setDoc(doc(db,'restaurants/ban-new'),restaurant('pending','owner')));
   await assertSucceeds(setDoc(doc(db,'restaurants/public-one/comments/allowed'),{uid:'owner',text:'allowed'}));
 });
 test('dashboard aggregates and moderation are restricted to verified admin',async()=>{
   const ad=admin().firestore(), v=ordinary().firestore(), guest=env.unauthenticatedContext().firestore();
   const queryUsers=(db)=>query(collection(db,'users'),where('accountType','in',['visitor','owner']));
   const count=await assertSucceeds(getCountFromServer(queryUsers(ad)));assert.equal(count.data().count,2);
   await assertFails(getCountFromServer(queryUsers(v)));
   await assertFails(updateDoc(doc(v,'restaurants/public-one'),{status:'removed'}));
   await assertSucceeds(setDoc(doc(v,'restaurants/public-one/comments/example'),{uid:'ordinary',text:'test'}));
   await assertSucceeds(deleteDoc(doc(ad,'restaurants/public-one/comments/example')));
   await assertSucceeds(updateDoc(doc(ad,'restaurants/public-one'),{status:'removed'}));
   await assertFails(getDoc(doc(guest,'restaurants/public-one')));
   await assertFails(getDocs(collection(guest,'restaurants/public-one/comments')));
   await assertSucceeds(updateDoc(doc(ad,'restaurants/public-one'),{status:'published'}));
   await assertSucceeds(getDoc(doc(guest,'restaurants/public-one')));
 });
