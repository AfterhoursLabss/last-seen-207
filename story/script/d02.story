episode 1: Wrong Number
day 2: Second pair of hands
date 2026-09-09

== block quiet @ 06:02
latha: Tanker has come
pillai: It is 6 am. Nobody was informed.
latha: I informed. I said 6 or 11
raju: sir he is asking who will hold the pipe

// Eight messages. N, O, T, A, L, O, N, E. Nothing may come between them that starts another way.
== li @ 07:48
script: Nice morning here in London, {name}! ☀️
* Good morning, {persona}. {li+1}
* It's three in the morning in London.
* You're up early.
script: On my way to the gym already 😄
script: Today I will be strong!
* Strong for what?
* Did you read what I wrote?
script: Are you eating well? You must eat
* You sound like my mother.
* I had biscuits.
* Are you?
script: Lunch for me is only salad 🥗
script: Oh, my boss is calling
beat 3
script: Now I am back! He only wanted to say hello
script: Everybody here says I work too much 🙈
beat 2
note: Not one of those was an answer to anything you said.
script: When you miss me today, read my messages from the beginning 😊
script: Only the beginning 🌸 {hes}
* You want me to miss you already?
    script: A little 🙈 Bye bye, {name}! Busy day!
* From the beginning. Okay.
    script: Yes! 😊 Bye bye, {name}! Busy day!

// Nandu is not convinced.
== nandu @ 10:31
did you close the phone at twelve
if promised_twelve
    * At twelve. And again at ten past two.
        so you closed it twice. that's not better, that's an encore
    * Define "close".
        oh no
else
    * I said I don't sleep.
        and i said that's what scares me. we're very consistent people
    * Define "close".
        oh no
* Something happened at 2:07. {nandu+1}
    at what
* Can I tell you something and you don't shout?
    i'm in a studio. i physically can't shout
me: At seven minutes past two {persona} wrote to me. Only it wasn't {persona}.
me: No hearts. No smileys. Somebody who types as if the phone is hot.
me: "Don't send me money. Whatever I write in the day, don't send."
beat 3
okay so don't be mad {hes}
i think it's the same play with better lighting
me: Meaning?
first they're sweet. then at night they're honest
and now you trust the honest one, because the honest one warned you about the sweet one
* They told me to keep my money.
    which is what i'd write too, if i wanted all of it and not just some
* Then why haven't they asked for anything?
    because it's wednesday
* You haven't read it. Read it. {+showed_nandu nandu+1}
    note: You send her six screenshots.
    beat 3
    hm
    hm {hes}
    i hate this
    me: What?
    if asked_danger
        nobody writes like that in a script. that person forgot for a second what they were doing
    else
        "one minute left. will you be awake tomorrow". nobody puts that in a script. it doesn't sell anything
    okay. i'm at sixty percent. the other forty is still better lighting
if was_kind | was_funny
    you were nice to a wrong number and it opened its mouth. that's how every horror film starts
else
    you told a scammer the truth and the scammer told you one back. i don't have a folder for that
* What if it's real?
    beat 2
    then it's worse
* What would convince you?
    sound
text can lie. voices can lie. rooms can't
nobody remembers to lie with the room
so if they send you a voice note, don't even listen to it. send it to me first
me: Why would they send a voice note?
scene four and a half. "so you know that i am real"
fact nandu: Believes that rooms can't lie.

== sms quiet @ 11:20
Reminder: parcel 7741 (1 tin, smells very good) can be collected until Thursday 6 pm.

== amma @ 12:40
Kanna. Did you collect. Amma
* On my way.
    You are saying that from a chair. Amma
* Tomorrow.
    Murukku does not wait for tomorrow. It becomes soft. Amma
* How did you know I'd forget?
    I have known you for some time. Amma
Captain uncle came in the morning. He asked about you. Amma
me: What did he want?
Nothing. He brought fish. He sat in Appa's chair and looked at the radios for ten minutes. Then he washed his own glass and went. Amma
* He's a good man.
    He carried your father. Front left side. Sixty six years old, and he did not let anybody take his place. Amma
* I never know what to say to him.
    He also does not know. So he brings fish. Amma
fact captain: Appa's oldest friend, from the ships. At the funeral he carried him, front left side.
if first_radio
    Your father would have cooked that fish on a radio. Amma
    me: What?
    The old sets became so hot. Once he dried his socks on the transmitter and the whole ship smelled. Amma
    fact appa: Once dried his socks on a ship's transmitter.
if keep_radios
    The scrap man is angry with me. I said next Friday. Amma
else
    The scrap man is happy. He said such things he buys by weight. Amma
    beat 2
    By weight. Amma
    * Amma, tell him to wait. {amma+1 +keep_radios -radios_go}
        I told him, my child will decide. So now you have decided. Amma
    * It's only metal now.
        That is what I said to the chair also. Amma
        It did not help. Amma

// Only the beginning.
== li @ 14:05
note: "Only the beginning." You scroll up to this morning. Eight messages, and all day something about them has bothered you.
puzzle word first_letters "Only the beginning"
    ask: {persona} asked you to read the morning again. Only the beginning.
    show: Nice morning here… / On my way… / Today I will… / Are you eating… / Lunch for me… / Oh, my boss… / Now I am back… / Everybody here…
    answer: NOT ALONE
    letters: NOTALONEISRK
    hint: Not the beginning of the chat. The beginning of each message.
    hint: The first one starts with an N, the second one with an O.
    done: N, O, T, A, L, O, N, E. In the middle of the day, in front of everybody.
clue not_alone "NOT ALONE": Written with the first letters of eight cheerful messages.
beat 2
note: You type "Found it" and delete it again. Somebody may be reading.
* I read it from the beginning. It starts well. {li+1}
    script: {hes} 😊
    script: You are a very good reader, {name}
* I missed you a little. So I read everything again. {li+1}
    script: {hes} 🌸
    script: Then it was good that I wrote so much
beat 2
script: My friends say I should send you my voice, so you know that I am real 🙈
I| script voice: Hi! It's me. I just wanted you to hear my voice, so you know that I am a real person. I hope you have a beautiful day. Don't work too hard, okay? Bye bye.
J| script voice: Hey. So, this is my voice. Now you know that I am a real person, right? I hope you have a great day. Don't work too hard, okay? Talk to you soon.
* You have a nice voice.
    script: Thank you! 🙈 I was so nervous
* Was that the first try?
    script: The fourth 😄

== nandu @ 14:19
me: Scene four and a half.
ha
HA
give
note: You forward the voice message.
don't talk to me for ten minutes
beat 4
@ 14:31
so
the voice is a professional. not singing professional. reading professional. i can hear the paper
so i threw the voice out. and what's left is the room
i won't tell you what i hear. i'm scared i'm making it up
you listen. then you tell me
puzzle mark behind_the_voice "Behind the voice"
    ask: Nandu took the voice away. Mark the three things that are left.
    sound: room
    show: A deep hum that never stops. A drumming on metal, high up. Tak-tak-tak, tak-tak, from everywhere at once.
    + Rain on a tin roof => It drums. It doesn't patter. That is metal.
    + A generator => Too even for anything that drives.
    + Keyboards, very many => Not two. Not ten.
    - Traffic in a big city => Traffic has gaps. This never stops.
    - A café => No cups. Nobody laughs.
    - Waves => Waves breathe. This doesn't.
    hint: Nobody in this room is talking. Listen to their hands.
    hint: The water hits something hard, above everybody's heads.
    done: A tin roof, a generator, and a whole room that types.
me: Rain on tin. A generator. Keyboards.
how many
* Thirty?
* More than I can count.
i get to about forty
forty people in one room and not one of them says a word
beat 2
have you ever heard forty people not talking {hes}
clue forty_keyboards "Forty keyboards": A tin roof in the rain, a generator, and about forty people who type. Nobody speaks.
* Still sixty percent?
    shut up
    ninety
* Are you okay?
    no. i'm going to sit with the cat who wants royalties
i'm sorry i said "better lighting"
fact nandu: Is never too proud to say sorry.

// Somebody else has the phone.
== li @ 16:10
coach: Hello {name}! I hope you are having a winning day.
coach: I was thinking about you. Question. Where do you see yourself one year from now?
note: No flowers. No sun. The sentences stand very straight.
* In a flat with water.
    coach: Small goals are also goals, champ.
* That's a big question for a Wednesday.
    coach: Big questions make big people.
* Where do you see me?
    coach: Free.
coach: Most people work their whole life and never ask for whom. I asked. It changed me.
coach: Do you have savings, {name}? Not how much. Only yes or no. I don't judge.
* A little.
    coach: A little is how everybody starts.
* No.
    coach: Thank you for your honesty. Honesty takes strength.
* You never asked me that before.
    coach: Today I care about you more than before.
coach: My uncle once showed me something. I was poor in my head, and he opened a window. One day I will tell you about it. When you are ready, champ.
beat 3
script: Haha, sorry, that was so serious! 🙈🌸
script: What did you have for lunch, {name}? 😊
* Who was that just now?
    script: What do you mean? 😊 {hes}
    script: Only me!
* "Champ"?
    beat 2
    script: I read it in a book 🙈 {hes}
* Rice. Real rice, this time. {li+1}
    script: I am so happy to hear that 😊 {hes}
clue third_hand "Somebody else typed": At ten past four the flowers stopped. "Champ." "Winning day." Ten minutes later the flowers came back.
clue three_minutes "Three minutes": "For three minutes nobody reads this. After that, everything is read."

== nandu @ 16:31
me: The uncle is here.
ALREADY?
me: "He opened a window."
somebody should really fix that window
beat 2
wait. they told you last night there would be an uncle
me: Yes.
so either they know the play because they're in it
or they know the play because they're IN it {hes}
you need a wall
* A what?
    a WALL. like in films. photos, string, a person with bad hair walking up and down
* I have the back of a wardrobe door.
    perfect. very low budget. i love it
you have string?
me: Red thread. From Amma's sewing tin.
of course you have your mother's sewing tin
fact me: Keeps Amma's sewing tin. Has never sewn anything.
nandu photo nandu_rain: me. at work. this is rain number eight {pass}
if pass
    * Who took the picture?
        nandu: a child. it asked me if i'm okay
        nandu: i said i'm recording the roof. it said "the roof knows that"
    * That's a very wet microphone.
        nandu: it has a raincoat. i don't. one of us cost more
        nandu: my mother says she paid four years of college so that i can stand under a tin roof. i said, amma, listen. and she put on the headphones
        beat 2
        nandu: she didn't say anything for ten minutes {hes}
        nandu: then she said, "it's the kitchen of my grandmother". so. that's why i do it

== block @ 19:02
pillai: Dear residents. Who has left one bucket in the lift.
latha: What colour
pillai: Why does the colour matter.
latha: If it is green it is mine
pillai: It is green.
latha: Then it is not mine. Mine is in the bathroom, I just checked
raju: sir bucket is going up and down since morning
* It's mine. Sorry. {+bucket}
    pillai: Thank you for your honesty. Please collect your bucket.
    latha: Beta keep it, it likes the lift
* Maybe it wants to see the building.
    pillai: This is not a joke group.
    latha: 😂😂😂
    pillai: Madam.
* [Say nothing. It is your bucket.]
    raju: sir now there is a cat in the bucket

== li @ 21:15
script: Good evening {name}! 🌙 How was your day?
* Long. Yours?
    script: Busy but happy! Many friends to talk to 😊
* Somebody put a bucket in our lift.
    script: Haha! Why? {hes}
    * Nobody knows. It goes up and down.
        script: I would pay money to see that 😄
    * It wanted to travel.
        script: Then it has a better life than some people 😄 {hes}
* I thought about your uncle.
    script: Oh, don't think about him today 🙈 {hes}
    script: Today only nice things
script: I am very tired. But you know what, {name}? Today was a good day
* Why?
    script: Because somebody read me 😊
* Good. {li+1}
script: Sleep well 🌸 Close the windows, there are mosquitoes!

== nandu @ 23:38
is the wall ready
me photo case_door: My wardrobe has never looked so worried.
oh it's beautiful. it's so bad. i'm crying
okay. tie something to something
puzzle connect wall_one "The wardrobe door"
    ask: Two pairs of cards explain each other. Tie them together.
    cards: not_alone photo_phones third_hand forty_keyboards three_minutes
    link not_alone - forty_keyboards: "Not alone" is not meant to comfort you. It is a number.
    link third_hand - three_minutes: One man reads what everybody writes. Except for three minutes.
    hint: How many people can sit under one tin roof?
    hint: Who reads "everything"? And when does he not?
    done: A hall full of people, and one pair of eyes. Every night those eyes close for three minutes.
me: It's a room. They sit there and write to people like me. And somebody walks behind them.
and at 2:07 he doesn't
me: And at 2:07 he doesn't.
beat 3
do you want me to stay up with you {hes}
* No. Sleep.
    i'll put the phone on loud
* Yes. {nandu+1}
    okay. i'm here. i'm not typing, i'm just here
* If you're awake anyway.
    i'm always awake anyway. i just do it in a healthier way than you

// 2:07
== appa quiet @ 02:05
me: Two minutes, Appa.
== li
window open
I| you read it
I| you READ it
J| You read the morning.
J| From the beginning. Only the beginning. I nearly fell from the chair.
* Not alone.
    I| not alone
    J| Not alone. Yes.
* You're very good at this.
    I| i wrote it in the toilet on my arm. then i washed my arm. then i typed it with him behind me
    J| I made it in the night, on a cigarette paper. Then I ate the paper. It was not seasoned.
* How many of you are there?
li: forty in this room. there are more rooms
I| everybody has phones. i have eleven
J| I have eleven phones. It is like having eleven children who all lie.
* My friend heard the keyboards.
    I| heard them?? from the voice note?
    I| tell your friend i love them
    J| From the voice message? Then your friend has better ears than God.
* What is the thing at 2:07?
    I| ok quick
I| there's a wall with screens. all our phones are on it, live. he sits there
I| at 2:07 it restarts. it takes 3 min. whoever built it was lazy. i pray for that man every night
J| There is a wall of screens. Every phone in this room is shown there, and he sits in front of it.
J| At 2:07 it restarts. Three minutes. Somebody built it badly. God bless him.
I| and the app thinks i've left. so for you it says i go at 2:07. like cinderella with bad shoes
J| And for that time the app thinks I am gone. So it says I left at 2:07. I am a ghost who types.
* My father's chat says the same. Last seen 2:07. {+told_last_seen li+1}
    beat 3
    I| what {hes del}
    J| When {hes del}
    beat 2
    I| sorry. someone walked past
    J| Sorry. Somebody walked past.
* Who was it at ten past four?
    I| coach
    J| We call him Coach. He likes that.
I| at 4 today he sat down in my chair. i was still on half of it
I| don't be funny with him. he likes funny people. then he studies them
J| In the afternoon he sat on my chair and typed with my hands beside him.
J| Be a little stupid with him. He respects it.
@ 02:08
I| can we not talk about here
J| Can we talk about something that is not here.
I| tell me something boring
I| pls. the most boring thing you have. i miss boring so much
J| Tell me something boring. Really boring. You do not know how much I miss it.
* A bucket has been travelling in our lift all day. {li+1}
    I| what colour
    me: Green.
    I| green
    I| ayyo. a green bucket. ok. ok i can see it
    J| What colour is it.
    me: Green.
    J| Green. Good. I can work with green.
* I have to collect a tin of murukku before six tomorrow. {li+1}
    I| your mother made it?
    me: My mother sends it by bus.
    I| and you'll forget and she'll know before you do
    J| Home murukku, or shop murukku.
    me: Home.
    J| Then what are you doing here. Go and stand in front of that counter now.
* My neighbour wrote five messages about a white car. {li+1}
    I| is it still there
    me: It was gone after the second one.
    I| and he kept writing
    I| i would die for this man
    J| Is the car still there.
    me: It left after the second message.
    J| And he wrote three more. That is a man with a clean life. I am jealous.
* Tell me about the last boring day you had. {3g li+2 +last_boring_day}
    beat 2
    if ira
        I| a thursday
        I| i ironed. it rained so the clothes smelled of iron and rain. my brother burnt the fish and said it was a style
        I| then i sat on the steps and did nothing. like really nothing. for maybe one hour
        I| i didn't even notice it. i thought i'd have a thousand of those
        fact li: The last boring day was a Thursday. She ironed. It rained. The fish burnt.
    else
        J| A Monday. I changed the gas cylinder.
        J| My sister said I was too loud. I said the cylinder was loud. We did not speak for one hour and then she made tea.
        J| I think about that cylinder nearly every day.
        J| If somebody had told me, I would have changed it slower.
        fact li: The last boring day was a Monday. He changed the gas cylinder.
fact li: Misses boring things most of all.
beat 1
bala: BRO 🔥
bala: this is not {li} sorry i mean not {persona} sorry forget that
bala: quick question. csk or mi. think carefully bro friendship is at stake
* CSK.
    bala: MARRY THIS PERSON
* MI.
    bala: i am giving the phone back. i will pray for you
* I don't watch cricket.
    bala: bro 💔
    bala: who hurt you
I| sorry. that was thambi
J| I apologise. That was our Thambi.
note: For a second there was a name. Then it was gone. You are not sure you should have seen it.
I| he's 19. he does voices. he's the only good thing in this room
J| He is nineteen. He can do everybody's voice. He is the only reason some of us still laugh.
@ 02:09
I| 1 min. are you ok? you never say
J| One minute. And you? You never say how you are.
* I'm okay.
    I| that's what people say here too
    J| We say that here also. It means something else.
* I'm tired. {li+1}
    I| me too
    I| but like this it's nice. being tired with someone
    J| Me too. But it is better with company.
* I didn't know I was waiting for 2:07 until it was 2:06. {li+2 +waited}
    I| {hes}
    beat 1
    I| ok you can't say things like that. i only have 40 seconds to feel it
    J| {hes}
    beat 1
    J| I will think about this sentence tomorrow for about eleven hours. Thank you.
I| goos night
I| GOOD night
J| Good kight.
J| Night. Good NIGHT.
* Goose night. {?ira} {li+1}
    I| 😭 goose night
* Good knight to you too. {?joel} {li+1}
    J| I am keeping that. Good knight.
* Good night. {li+1}
set +goose
window close
script: Sleep tight {name}! 🌸😴
seen "last seen today at 2:07 AM"
beat 3

// He knows your name.
== nandu @ 02:12
me: It's real.
i know
me: There are forty of them. One is nineteen and likes CSK.
beat 2
i know {name}. i believed it at the rain
go to bed. please
== coach @ 02:14
coach: Good evening {name}. Great energy today.
coach: We have not met. People call me Coach.
end "Nobody reads anything for three minutes. That is what they said. He wrote to you four minutes after."
