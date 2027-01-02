episode 1: Wrong Number
day 1: Saturday still on?
date 2026-09-08

// What was already on the phone.
== appa quiet
date 2026-03-12
@ 18:40
The sparrow is back on the antenna. I have not told her it is not a real tree. Over.
me: Tell her. She can handle it.
She has children to think of. Over.
date 2026-03-13
@ 19:20
Did you eat. Over.
@ 21:05
When you have time, call me. Not urgent. It is about a friend of mine. Over.
seen "last seen 14 March at 2:07 AM"
ticks sent
date 2026-03-29
@ 02:07
me: You never told me which friend.
date 2026-05-02
@ 02:07
me: Amma says the house is too quiet. She won't say it's the radios.
date 2026-07-19
@ 02:07
me: Number nine today. Not her.
date 2026-08-30
@ 02:07
me: Number thirteen. Not her either.

== amma quiet
date 2026-09-07
@ 20:02
Kanna. I sent murukku by bus parcel. Collect before Thursday. Amma
me: I told you not to carry heavy things to the bus stand.
It is murukku. Not cement. Amma

== nandu quiet
@ 23:30
i recorded a cat today and now the cat wants royalties
me: Pay the cat.
react nandu 😂 "Pay the cat"
in fish or in upi

== sms quiet
date 2026-09-08
@ 11:05
Parcel 7741 (1 tin, smells good) is at the bus stand counter. Collect before Thursday.

== block quiet
@ 18:12
pillai: Dear residents. White Swift is parked again in front of motor room. This is last warning.
latha: Which Swift
pillai: White.
latha: Mine is silver
pillai: Madam nobody said it is yours.
react raju 🙏 "nobody said it is yours"
raju: sir swift is gone
pillai: Good. This is last warning.

// A mistake.
== li @ 21:42
script: Hi Karthik! 😊 Saturday still on?
script: I already booked the table. Window side, just like you wanted 🙈
* Wrong number.
    script: Wrong number?? Oh no 😱
* Who is Karthik?
    script: Haha, always joking 😄
    script: Wait
    script: You are really not Karthik?
    * Not even a little.
* What's on Saturday?
    script: Dinner, silly! 😄 You said you would wear the blue shirt
    * I don't own a blue shirt. I'm not Karthik.
    script: Oh no 😱
script: I am so, so sorry 😅 I typed one digit wrong
script: You must think I am crazy 🙈
* It happens. {+was_kind li+1}
    script: You are kind. Most people just block me 🥺
* A little, yes. {+was_honest}
    script: Haha! An honest person. I like honest people 😊
* No problem. Good luck with Karthik. {+was_funny li+1}
    script: Haha! He will need luck, not me 😄
    script: Wait, don't go yet
script: Let me apologise properly. What is your name?
ask name "Your first name" 20: {name}.
if name=karthik
    script: Karthik? {hes}
    script: Your name is really Karthik?
    * It's a common name.
        script: Then I have the right name and the wrong person 😄 That never happened before!
    * So your table is still free on Saturday?
        script: Haha! You are quick 😄
else
    script: {name} {hes}
    beat 2
    script: What a beautiful name ✨
script: {name}, can I ask? Are you a boy or a girl? I don't want to be rude 🙈
* I'm a guy. {pron=he li=ira}
* I'm a woman. {pron=she li=joel}
* I'd rather not say. {pron=they}
    script: A mystery person 😄 I respect that
    script: Then only one question. Coffee with a girl, or coffee with a boy?
    * With a girl. {li=ira}
    * With a boy. {li=joel}
script: Good! Good 😊
script: One second
beat 3
I| script photo sofia_cafe: This is me, so you know I am a real person 😊
J| script photo daniel_cafe: This is me, so you know I am a real person 😊
script: I am {persona}. I live in London, but my heart is in India 🇮🇳
rename "+44 7700 900207" as script
* Nice to meet you, {persona}.
    script: Nice to meet you too, {name}! You see, one wrong digit and two friends 😊
* You send your photo to every wrong number?
    script: Only to the polite ones 🙈
* That's a lot of light for one café.
    script: London summer! ☀️
script: I believe people meet for a reason. Maybe the universe typed the wrong digit on purpose ✨
note: You saved this number as "Number 14".
rename "Number 14" as script
fact me: Answers wrong numbers. This is the fourteenth.

// The one who knows.
== nandu @ 21:53
are you home
you've been "online" for eleven minutes and you have not liked my onion video
so either you're ordering dinner or
* I'm ordering dinner.
    what
    * Dosa.
        too fast. you're lying. a hungry person thinks about it
    * Something.
        nobody has ever ordered "something"
    it's another one. isn't it
    me: It's another one.
* Or what?
    or it's another one
    me: It's another one.
* It's another one. {nandu+1 +told_nandu}
{name}.
which number is it now
me: Fourteen.
fourteen
you know what other people do with wrong numbers? they say "wrong number". then they live their lives
you said you'd stop at ten
you swore on my mother's filter coffee
* This is the last one.
    you said that at twelve. and at thirteen you said thirteen is lucky in italy
* I just want to see how it goes.
    you know how it goes. you could sell tickets
* Maybe this is the one. {+maybe_the_one}
    beat 2
    that's what scares me
it won't bring him back
beat 3
sorry {hes}
i shouldn't type when i'm scared
* It's okay. {nandu+1}
    it's not but thank you
* Don't.
    okay
    okay. i won't
okay. tell me everything. name, face, is it crypto or is it a sick dog
me: {persona}. No dog yet. No crypto yet.
"yet" 
fine. then let me guess how the rest goes. you check my homework
puzzle order know_the_script "You know this script"
    ask: Fourteen strangers, one play. Put the scenes in the right order.
    - A wrong number, and somebody else's name
    - "So sorry! You are so kind"
    - A photo, to prove that they are real
    - Good morning, every single morning
    - An uncle who is very lucky with money
    - "Only a small amount. Just to try"
    hint: The photo comes on the first evening.
    hint: Nobody talks about the uncle before you have said good morning back for a while.
    done: Six scenes. You could play both parts by now.
full marks
it's a bit sad that you got full marks
* It's research.
    it's a nightly serial and you're the only one watching
* They all have the same writer.
    a bad one. who books a window table in a message
    nobody. nobody says "window side"
so where are we now. scene three?
me: Scene three. The photo came four minutes after hello.
efficient
promise me you'll close the phone at twelve
* At twelve. {+promised_twelve}
    i'm writing it down. i have a very bad handwriting but i'm writing it down
* I don't sleep anyway.
    i know
    that's the other thing i'm scared of
fact nandu: Sound designer. Has recorded eleven kinds of rain.
go eat your "something"

// Sofia, or Daniel, is very interested.
== li @ 22:06
script: Sorry, I was making tea ☕
script: So tell me about you, {name}! Where do you live?
* Chennai. {city=chennai}
    script: Chennai! So you have the sea 🌊
    script: Do you go there? To the sea? {hes}
    * Every Sunday.
        script: That is good. People who live near it forget
    * Almost never.
        script: You should go. Really
* Bengaluru. {city=bengaluru}
    script: Bengaluru! The garden city 🌳
    script: Is it true that it takes two hours to go anywhere?
    * It takes two hours to leave my street.
        script: Haha! Then you have time to talk to me 😄
    * Only if it rains. Or if it doesn't.
        script: Haha! 😄
* Hyderabad. {city=hyderabad}
    script: Hyderabad! Biryani 😍
    script: Please eat one full plate for me {hes}
    * You can't get biryani in London?
        script: Not like that 🙈
    * I'll send you a photo.
        script: No no, photo is torture 😄
fact me: Lives in {city}, B Block, second floor.
script: And what do you do all day, in {city}?
* I'm a nurse. Nights, mostly. {work=nurse}
    script: A nurse! An angel 👼
    script: So you are awake when everybody else is asleep {hes}
    fact me: A nurse. Mostly nights.
* I test software. I look for what's broken. {work=tester}
    script: Wow, so smart! 🤓
    script: And when you find something broken, does somebody come and fix it? {hes}
    * If I'm loud enough.
        script: I hope you are loud 😊
    * Not always.
        script: No. Not always
    fact me: Tests software. Finds what is broken.
* I write subtitles for films. {work=subtitles}
    script: Like in the cinema! Wow 🎬
    script: So you know what people are saying even when there is no sound {hes}
    fact me: Writes subtitles. Knows what people say when there is no sound.
script: I work in travel ✈️ I see so many places. But always alone, you know?
* What do you see from your window right now?
    script: Right now? Big Ben 😄
    * From your bed?
        script: If I lean a little 🙈
* How is the weather over there?
    script: Sunny the whole day! ☀️ I had to buy sun cream
* Do you miss home?
    script: Every day {hes}
    script: But London is also my home now! 😊
script: I am at home already. Only me, my tea and my cat 😊
* What's the cat called?
    script: Manager {hes}
    * Manager?
        script: He does nothing all day and everybody is afraid of him
        script: 😄
    * That's the first thing you said that I believe.
        script: Haha! What do you mean? 😊
    fact script: Has a cat called Manager. Probably true.
    set +knows_cat
* No Karthik?
    script: Haha! Poor Karthik. He did not even reply 😅
    script: My cat is better company
* Alone in London on a Tuesday?
    script: It is not so bad. The cat listens 😄
clue says_london "What they say: London": "I live in London. It was sunny the whole day."
clue says_alone "What they say: alone": "Only me, my tea and my cat." One person, one evening.
script: And you, {name}? Do you live alone?
* With my father's old radio. {li+1 +told_radio}
    script: A radio {hes}
    beat 2
    script: That is so old school! 😄 Does it still work?
    * It makes a very good silence.
        script: That is a strange thing to say {hes}
        script: I like it
    * When it wants to.
        script: Like a cat 😄
* Alone, yes.
    script: Then we are two 😊
* Why do you ask?
    script: Just curious! I am a curious person 🙈
script: Tell me one thing that made you smile today
* A man in my building wrote four messages about a parked car.
    script: Haha! And was it his car?
    * It was nobody's car. It's always nobody's car.
        script: I love this man 😄
* Nothing yet. It's not over.
    script: It is 10:20 at night, {name} 😄
    script: But okay. I like that answer
* My mother sent snacks by bus.
    script: By bus? Alone? 😄 The snacks travel more than me
    beat 1
    script: I mean, I travel a lot too! For work! ✈️

// Amma.
== amma @ 22:24
Kanna. Did you eat. Amma
* I ate.
    What did you eat. Amma
    * Rice.
        You are saying rice because it is the first thing. Amma
    * Biscuits.
        Biscuits is not a dinner. Biscuits is what you give a guest you don't like. Amma
* Not yet.
    It is ten twenty four. Amma
    Even the dog next door has eaten. Amma
* Did you?
    I asked first. Amma
The scrap man is coming on Friday. For the radios. Amma
me: Which radios?
All. Amma
amma photo radio_shop: See how much place they take. Amma
fact amma: Signs every message, so you know it was her.
* Please don't sell them yet. {amma+1 +keep_radios}
    They do not even make a sound any more. Amma
    me: They never made a sound when he was not there either.
    beat 3
    That is true. Amma
    I will tell the man to come one week later. Amma
* It's your house, Amma. {+radios_go}
    Yes. Amma
    It has become a very big house. Amma
* Did you take his photo down?
    beat 3
    Why are you asking that. Amma
    me: Last time there was a clean square on the wall.
    The nail was loose. Amma
* Tell me about the first one he brought home. {3g amma+1 +first_radio}
    beat 2
    Why suddenly. Amma
    me: Because you never told me.
    amma voice: It was not his. It was my father's radio. It had stopped, so my father called the boy from the radio shop. He came, he opened it, he closed it, it played. Next week it stopped again. He came again. Third time my father said, this boy knows nothing. But I had seen it. Every time he closed the radio, he kept one small screw in his pocket.
    amma voice: So that he had to come back. Four times he came. The fourth time I gave him tea and said, now please put the screw.
    me: You never told me this!
    You never asked what a screw costs. Amma
    beat 2
    Now go and sleep. Amma
    fact amma: Married a boy who kept stealing one small screw.
Close the balcony door. Mosquitoes. Amma
fact appa: Radio officer on ships for fifteen years. After that, a shop full of radios in Thoothukudi.

// The wall of the building.
== block quiet
@ 22:31
latha: Water tanker is coming tomorrow 6 am or 11 am
pillai: Which one.
latha: Yes
pillai: Madam this is not an answer.
raju: sir tanker man says god knows
== li @ 22:38
script: Are you still awake, {name}? 😊
* Still here.
* You again.
    script: Me again! 🙈
script: I was thinking. It is nice to talk to somebody who does not want anything from me
* That's usually my line.
    script: Haha! What do you mean?
* What do people usually want?
    script: {hes} Everybody wants something 😊
* How many people do you talk to?
    script: Only you! 🙈
    script: Only you tonight
me: Can I ask about your photo?
script: Of course! Ask me anything 😊
* Where was it taken?
    script: My favourite café, near the river. They know my name there
* Who took it?
    script: The waiter! He is a big talent 😄
clue photo_palms "In the photo: palm trees": Behind the window, two palm trees bend in heavy rain.
clue photo_phones "In the photo: five phones": At the edge of the table, five phones lie in a row. All of them are on.
note: You look at the photo again. This time not at the face.
puzzle connect photo_lies "Two things that can't both be true"
    ask: Tap two cards that do not fit together, and tie a thread between them.
    cards: says_london photo_palms says_alone photo_phones
    link says_london - photo_palms: Palm trees don't grow on the Thames. And it was raining.
    link says_alone - photo_phones: Nobody who is alone needs five phones.
    hint: One card talks about a place. Which other card shows a place?
    hint: Who owns five phones, and why are they all switched on?
    done: The face is the only thing in this picture that was meant for you.
* Nice palm trees. {li+1 +saw_palms}
    script: {hes} Haha, what palm trees? 😄
    script: It is a wallpaper! The café is very modern 😊
    * Wet wallpaper.
        beat 3
        script: You look very carefully at things, {name} {hes}
* [Say nothing about it] 
    me: It's a good photo.
    script: Thank you! I am not very photogenic 🙈
* Whose phones are those?
    script: {hes} My friends' phones 😊 They went to the counter
    script: We have a rule: no phones while we eat!
script: I have to sleep now. Tomorrow is a big day!
script: Can I write to you again? In the morning? 🌸
* Sure. Good night, {persona}. {+nice_to_script}
    script: Good night {name}! You are a good person. I can feel it ✨
* You will anyway.
    script: Haha! You know me already 😄 Good night!

// A call about rain.
== nandu @ 23:24
i need your ears
nandu call voice
    note: Rain, very close. Then it stops, because she switches it off.
    nandu: Okay, hi. Sorry. That was the wrong rain.
    nandu: I have two rains here. One is for a sad scene. One might be onions. Tell me which one is onions.
    * Play them.
        note: Rain. Then something that is also rain.
        me: The second one is onions.
        nandu: The second one is an actual onion. In oil. You still have it.
    * It's half past eleven, Nandu.
        nandu: The rain doesn't know that.
    nandu: Anyway. I am not calling about rain.
    me: I know.
    nandu: What do you want from them? These people. If one day you get the right one, what happens then?
    * I want them to say his name.
        note: She breathes in, and says nothing for a moment.
        nandu: Okay. That's a better reason than I thought.
    * I want to know how they sleep.
        nandu: Probably better than you. That's the horrible part.
    * I don't know.
        nandu: That's the first honest thing you've said about it since summer.
    nandu: Listen. I work with sound. I can hear when somebody is smiling on the phone. I can hear when you lie.
    nandu: So if this gets strange, you don't text me. You call.
    * I'll call. {nandu+1 +will_call}
        nandu: Good. Good.
    * It's only a chat.
        nandu: It was only a chat for him too.
        note: Neither of you says anything for a while.
        nandu: Sorry. Sorry. It's late and I'm full of onions.
    nandu: Eat something. Food. Not biscuits.
    me: Have you been talking to my mother?
    nandu: Every Sunday. She likes me more.
fact nandu: Talks to Amma every Sunday.

// Nobody sleeps.
== appa @ 01:48
me: Can't sleep.
note: His radio stands on your shelf, above the fridge. It is the only one Amma let you take.
me photo appa_radio: Still doesn't like me.
note: Every night, before he slept, he turned the dial to the same place and listened for three minutes.
puzzle tune radio_500 "Appa's radio"
    ask: Turn the dial to the place where he always listened.
    answer: 500
    min: 400
    max: 600
    near: 2
    unit: kHz
    hint: It is a round number, in the middle of the dial.
    hint: Ships once called for help on 500.
    done: 500. Nobody has sent anything here for years. Only a soft hiss, like somebody who is about to speak.
fact appa: Listened to 500 kHz every night for three minutes. Nobody was there any more.
me: There's nothing there, Appa.
me: I still listened for three minutes.
@ 02:06
me: It's 2:06.
beat 2

// 2:07
== li
window open
I| are you awake
I| {name}
I| answer fast pls. i have 3 min
J| Are you awake.
J| {name}. Please answer fast. I have three minutes.
* Who is this?
    I| not sofia
    J| Not Daniel.
* {persona}? You sound different.
    I| there is no sofia
    J| There is no Daniel.
* It's two in the morning.
    I| i know. it's the only time
    J| I know. It is the only time I have.
I| listen. only listen
J| Listen to me.
li: don't send me money
I| whatever i write in the day. there will be an uncle. there will be an app. maybe someone is sick. don't send
I| not one rupee
J| Tomorrow or after there will be an uncle. Then an app. Then somebody is in hospital.
J| Do not send anything. Not one rupee.
beat 2
* Is this the new script? {+doubted}
    I| ha
    I| i wish i was that clever
    J| If it is, it is a bad one, no? I am asking you to keep your money.
* Why are you telling me this? {li+1}
    if was_kind
        I| because you said "it happens"
        I| you know what people usually say to me
        J| You said "It happens." You should see what other people write to me.
    elif was_funny
        I| because you wished karthik good luck
        I| i had to put my hand over my mouth
        J| You wished Karthik good luck. I had to look down so nobody saw my face.
    else
        I| because you said i'm a little crazy. and you were right
        I| everyone else is so polite until they aren't
        J| You said the truth, even when it was a small thing. I needed somebody like that.
* Who are you?
    I| can't say. they search for names
    J| I cannot write my name. They search for names.
I| for 3 minutes nobody reads this. after that everybody does
J| For three minutes nobody reads this. After that, everything is read.
* Who is "they"? {li+1}
    I| the people who have my passport
    J| The people who have my passport.
* Are you in danger? {li+2 +asked_danger}
    li: {hes} yes
    I| wow
    I| ok. nobody asked that in a long time. give me a second. no. no seconds. go on
    J| Sorry. It is a long time since somebody asked. I forgot what to do with my face.
* Where are you?
    I| i don't know what it's called. there's a river
    J| I do not know the name. There is a river. At night it is louder.
@ 02:08
I| at 2:10 i'm sofia again
I| be nice to her. please
J| At 2:10 I am Daniel again. Please be nice to him.
* Why should I be nice to {persona}?
* She isn't real. You are. {?ira} {li+1}
* He isn't real. You are. {?joel} {li+1}
    J| He has hours. And a target. That is real enough.
I| because they count what she does. when she does badly i don't eat
I| i'm not saying it for drama. it's just how it works
J| They count what he does. On a bad day I do not eat. It is not drama, it is only arithmetic.
* I'll be nice to {persona}. {li+1 +will_be_nice}
    I| thank you
    I| she'll be unbearable
    J| Thank you. He will be very annoying. I am sorry in advance.
* This could still be a trick.
    I| yes
    I| if i was you i'd think that too. keep thinking it. just don't send money
    J| Yes. Keep thinking that. It is the healthy thing to think. Only do not pay.
@ 02:09
I| one min
I| will you be awake tomorrow. same time
J| One minute left. Will you be awake tomorrow? You do not have to.
* I'll be here. {li+1 +promised_back}
    I| ok
    I| ok ok ok
    J| Good. I will think of something better to say.
* I don't know yet.
    I| that's fair
    J| Fair.
* I'm always awake at 2:07. {+always_awake}
    li: i know {hes del}
    beat 1
    I| ok
    I| tomorrow then
    J| Tomorrow, then.
I| go now. and never write first at night. never. wait for me
J| Go now. And at night never write first. Wait for me. Please.
window close
script: Good night {name}! Sweet dreams 🌸😴✨
seen "last seen today at 2:07 AM"
beat 2
note: It is 2:11. The last message came one minute ago. At the top of the chat it says: last seen today at 2:07 AM.
clue seen_stranger "Number 14: last seen 2:07": They wrote until 2:10. The app says they left at 2:07.

== appa @ 02:14
note: There is one other chat on this phone that says the same.
clue seen_appa "Appa: last seen 2:07": 14 March, 2:07 AM. He was found at six. The phone was in his hand.
me: Appa.
me: Somebody else keeps your hours.
end "Two people on this phone were last seen at 2:07. One of them has been dead since March."
