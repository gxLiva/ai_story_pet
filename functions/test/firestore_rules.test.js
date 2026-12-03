const assert = require("node:assert/strict");
const {readFileSync} = require("node:fs");
const test = require("node:test");

const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  doc,
  getDoc,
  getDocs,
  query,
  deleteDoc,
  setDoc,
  updateDoc,
  where,
} = require("firebase/firestore");

let environment;

test.before(async () => {
  environment = await initializeTestEnvironment({
    projectId: "demo-ai-story-pet",
    firestore: {
      host: "127.0.0.1",
      port: 8080,
      rules: readFileSync("firestore.rules", "utf8"),
    },
  });

  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(
        doc(context.firestore(), "userProfiles/reader-1"),
        {ownerId: "reader-1", profileType: "self"},
    );
    await setDoc(
        doc(context.firestore(), "accounts/reader-1"),
        {
          name: "Reader One",
          email: "old@example.com",
          emailLower: "old@example.com",
          isParent: false,
        },
    );
    await setDoc(
        doc(context.firestore(), "userProfiles/legacy-reader"),
        {name: "Legacy Reader", onboardingCompleted: false},
    );
    await setDoc(
        doc(context.firestore(), "userProfiles/child-1"),
        {
          ownerId: "child-1",
          profileType: "self",
          name: "Sam",
          age: 12,
        },
    );
    await setDoc(
        doc(context.firestore(), "accountLinks/child-1"),
        {childId: "child-1", parentId: "parent-1"},
    );
    await setDoc(
        doc(context.firestore(), "linkRequests/request-1"),
        {
          senderId: "parent-1",
          recipientId: "child-1",
          status: "pending",
        },
    );
    await setDoc(
        doc(
            context.firestore(),
            "userProfiles/reader-1/stories/personalized",
        ),
        {id: "personalized", title: "Test story"},
    );
    await setDoc(
        doc(context.firestore(), "stories/shared-story"),
        {id: "shared-story", title: "Shared story", published: true},
    );
    await setDoc(
        doc(context.firestore(), "stories/draft-story"),
        {id: "draft-story", title: "Draft story", published: false},
    );
  });
});

test.after(async () => {
  await environment.cleanup();
});

test("a reader can read their own story", async () => {
  const database = environment.authenticatedContext("reader-1").firestore();

  await assertSucceeds(
      getDoc(doc(database, "userProfiles/reader-1/stories/personalized")),
  );
});

test("another reader cannot read the story", async () => {
  const database = environment.authenticatedContext("reader-2").firestore();

  await assertFails(
      getDoc(doc(database, "userProfiles/reader-1/stories/personalized")),
  );
});

test("a parent can read their child profile and its data", async () => {
  const childStoryPath =
      "userProfiles/child-1/readingProgress/shared-story";
  const childProfilePath = "userProfiles/child-1";
  const parentDatabase = environment
      .authenticatedContext("parent-1")
      .firestore();
  const childDatabase = environment
      .authenticatedContext("child-1")
      .firestore();
  const otherDatabase = environment
      .authenticatedContext("parent-2")
      .firestore();

  await assertSucceeds(getDoc(doc(parentDatabase, childProfilePath)));
  await assertSucceeds(
      setDoc(doc(childDatabase, childStoryPath), {
        storyId: "shared-story",
        completed: true,
      }),
  );
  await assertSucceeds(getDoc(doc(parentDatabase, childStoryPath)));
  await assertFails(
      setDoc(doc(parentDatabase, childStoryPath), {completed: false}),
  );
  await assertSucceeds(
      updateDoc(doc(parentDatabase, childProfilePath), {
        name: "Samuel",
        hobbies: ["Drawing"],
      }),
  );
  await assertFails(
      updateDoc(doc(parentDatabase, childProfilePath), {ownerId: "parent-1"}),
  );
  await assertFails(getDoc(doc(otherDatabase, childProfilePath)));
  await assertFails(getDoc(doc(otherDatabase, childStoryPath)));
});

test("an account can create only its own self profile", async () => {
  const database = environment
      .authenticatedContext("new-reader")
      .firestore();

  await assertSucceeds(
      setDoc(doc(database, "userProfiles/new-reader"), {
        ownerId: "new-reader",
        profileType: "self",
        name: "Sam",
      }),
  );
  await assertFails(
      setDoc(doc(database, "userProfiles/not-my-profile"), {
        ownerId: "new-reader",
        profileType: "self",
        name: "Alex",
      }),
  );
});

test("an account can sync only its verified authentication email", async () => {
  const database = environment
      .authenticatedContext("reader-1", {email: "New@Example.com"})
      .firestore();
  const account = doc(database, "accounts/reader-1");

  await assertSucceeds(
      updateDoc(account, {
        email: "New@Example.com",
        emailLower: "new@example.com",
      }),
  );
  await assertFails(
      updateDoc(account, {
        email: "different@example.com",
        emailLower: "different@example.com",
      }),
  );
  await assertFails(updateDoc(account, {isParent: true}));
});

test("a reader can complete onboarding on a current profile", async () => {
  const database = environment
      .authenticatedContext("reader-1")
      .firestore();

  await assertSucceeds(
      updateDoc(doc(database, "userProfiles/reader-1"), {
        age: 10,
        gender: "Female",
        readingGoals: ["Read more"],
        hobbies: ["Drawing"],
        onboardingCompleted: true,
      }),
  );
});

test("a reader can repair and complete a legacy self profile", async () => {
  const database = environment
      .authenticatedContext("legacy-reader")
      .firestore();

  await assertSucceeds(
      updateDoc(doc(database, "userProfiles/legacy-reader"), {
        ownerId: "legacy-reader",
        profileType: "self",
        age: 12,
        gender: "Male",
        readingGoals: ["Build confidence"],
        hobbies: ["Games"],
        onboardingCompleted: true,
      }),
  );
});

test("only request parties and linked parties can read relationship data", async () => {
  const parentDatabase = environment
      .authenticatedContext("parent-1")
      .firestore();
  const childDatabase = environment
      .authenticatedContext("child-1")
      .firestore();
  const outsiderDatabase = environment
      .authenticatedContext("outsider")
      .firestore();

  await assertSucceeds(
      getDoc(doc(parentDatabase, "linkRequests/request-1")),
  );
  await assertSucceeds(
      getDoc(doc(childDatabase, "linkRequests/request-1")),
  );
  await assertFails(
      getDoc(doc(outsiderDatabase, "linkRequests/request-1")),
  );
  await assertSucceeds(getDoc(doc(parentDatabase, "accountLinks/child-1")));
  await assertSucceeds(getDoc(doc(childDatabase, "accountLinks/child-1")));
  await assertFails(getDoc(doc(outsiderDatabase, "accountLinks/child-1")));
});

test("a child can read an empty parent connection", async () => {
  const childDatabase = environment
      .authenticatedContext("child-without-parent")
      .firestore();

  const snapshot = await getDoc(
      doc(childDatabase, "accountLinks/child-without-parent"),
  );
  assert.equal(snapshot.exists(), false);
});

test("a signed-out reader cannot read the story", async () => {
  const database = environment.unauthenticatedContext().firestore();

  await assertFails(
      getDoc(doc(database, "userProfiles/reader-1/stories/personalized")),
  );
});

test("a mobile client cannot write a generated story", async () => {
  const database = environment.authenticatedContext("reader-1").firestore();

  await assertFails(
      setDoc(
          doc(database, "userProfiles/reader-1/stories/another-story"),
          {id: "another-story"},
      ),
  );
});

test("a reader can store and read only their own reading progress", async () => {
  const readerDatabase = environment
      .authenticatedContext("reader-1")
      .firestore();
  const otherDatabase = environment
      .authenticatedContext("reader-2")
      .firestore();
  const progressPath = "userProfiles/reader-1/readingProgress/shared-story";

  await assertSucceeds(
      setDoc(doc(readerDatabase, progressPath), {
        storyId: "shared-story",
        currentPageIndex: 2,
        completed: false,
      }),
  );
  await assertSucceeds(getDoc(doc(readerDatabase, progressPath)));
  await assertFails(getDoc(doc(otherDatabase, progressPath)));
  await assertFails(
      setDoc(doc(otherDatabase, progressPath), {completed: true}),
  );
});

test("a reader can store and read only their own practice progress", async () => {
  const readerDatabase = environment
      .authenticatedContext("reader-1")
      .firestore();
  const otherDatabase = environment
      .authenticatedContext("reader-2")
      .firestore();
  const progressPath = "userProfiles/reader-1/practiceProgress/shared-story";

  await assertSucceeds(
      setDoc(doc(readerDatabase, progressPath), {
        storyId: "shared-story",
        selectedActionId: "ask-for-help",
        completed: true,
      }),
  );
  await assertSucceeds(getDoc(doc(readerDatabase, progressPath)));
  await assertFails(getDoc(doc(otherDatabase, progressPath)));
  await assertFails(
      setDoc(doc(otherDatabase, progressPath), {completed: true}),
  );
});

test("a reader can store and read only their own growth activity", async () => {
  const readerDatabase = environment
      .authenticatedContext("reader-1")
      .firestore();
  const otherDatabase = environment
      .authenticatedContext("reader-2")
      .firestore();
  const activityPath =
      "userProfiles/reader-1/growthActivity/20261028_reading_shared-story";

  await assertSucceeds(
      setDoc(doc(readerDatabase, activityPath), {
        type: "reading",
        storyId: "shared-story",
        localDateKey: "2026-10-28",
      }),
  );
  await assertSucceeds(getDoc(doc(readerDatabase, activityPath)));
  await assertFails(getDoc(doc(otherDatabase, activityPath)));
  await assertFails(
      setDoc(doc(otherDatabase, activityPath), {type: "practice"}),
  );
});

test("a reader can create and remove only their own reflections", async () => {
  const reflectionPath = "userProfiles/reader-1/reflections/reflection-1";
  const reflection = {
    sourceType: "story",
    sourceLabel: "Mia Joins the Game",
    text: "Asking to join can be brave.",
    colorValue: 4294957432,
  };
  const readerDatabase = environment
      .authenticatedContext("reader-1")
      .firestore();
  const otherDatabase = environment
      .authenticatedContext("reader-2")
      .firestore();

  await assertSucceeds(setDoc(doc(readerDatabase, reflectionPath), reflection));
  await assertSucceeds(getDoc(doc(readerDatabase, reflectionPath)));
  await assertFails(getDoc(doc(otherDatabase, reflectionPath)));
  await assertFails(setDoc(doc(otherDatabase, reflectionPath), reflection));
  await assertFails(deleteDoc(doc(otherDatabase, reflectionPath)));
  await assertSucceeds(deleteDoc(doc(readerDatabase, reflectionPath)));
});

test("an authenticated reader can read a published shared story", async () => {
  const database = environment.authenticatedContext("reader-2").firestore();

  await assertSucceeds(getDoc(doc(database, "stories/shared-story")));
});

test("an authenticated reader can list published shared stories", async () => {
  const database = environment.authenticatedContext("reader-2").firestore();
  const publishedStories = query(
      collection(database, "stories"),
      where("published", "==", true),
  );

  await assertSucceeds(getDocs(publishedStories));
});

test("a signed-out reader cannot read a shared story", async () => {
  const database = environment.unauthenticatedContext().firestore();

  await assertFails(getDoc(doc(database, "stories/shared-story")));
});

test("a reader cannot read an unpublished shared story", async () => {
  const database = environment.authenticatedContext("reader-1").firestore();

  await assertFails(getDoc(doc(database, "stories/draft-story")));
});

test("a mobile client cannot publish a shared story", async () => {
  const database = environment.authenticatedContext("reader-1").firestore();

  await assertFails(
      setDoc(doc(database, "stories/client-story"), {
        id: "client-story",
        title: "Client story",
        published: true,
      }),
  );
});
