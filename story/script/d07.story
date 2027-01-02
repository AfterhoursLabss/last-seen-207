episode 3: Gate Three
day 7: What the window sees
date 2026-09-18

// Three nights in between.
== li quiet
date 2026-09-15
@ 02:07
I| boring thing of the day pls
me: I descaled the kettle.
I| DESCALED
I| say more
me: It was white inside. Now it isn't.
I| that's the hottest thing anyone ever wrote to me at 2am
J| Recipe, part one. I give you one step every night. So you have to come back.
J| Step one. Onions. Slowly. Most people fail here already.
me: How slowly?
J| Until somebody in the house asks what smells so good.
@ 02:09
I| goose night kettle
J| Good knight.
date 2026-09-16
@ 02:07
I| i sang today. in the toilet with the water on. there were four people waiting outside and not one knocked
me: What did you sing?
I| an old one. about rain. i don't know who taught me
I| afterwards one girl said do it again tomorrow. like ordering tea
J| Step two. Tomatoes. You do not cut them. You are angry at them, with your hand.
me: I'm very good at that.
J| I thought so. You have the hand of a person who is polite all day.
@ 02:08
me: What do you do first? When you're out?
I| the sea
me: And second?
I| the sea. you go in, you come out, you go in
J| I cook for somebody. It does not matter what. Somebody sits there and I put a plate in front of them, and they do not know how big that is.
date 2026-09-17
@ 02:07
I| when you laugh do you make a sound or only air
me: Air first. Then a sound, if it's good.
I| ok. i'm collecting it
J| Step three is waiting. Nothing happens. You only stand there. People think that is not cooking, but it is all of cooking.
me: We're good at step three.
J| We are, no? {hes}
@ 02:08
I| ok. serious now. you said the inspector needs to know where
I| there's one window at the end of the corridor. i have a phone where the camera still works
J| Now serious. You said that the inspector needs a place.
J| There is one window at the end of the corridor. One of my phones still has an eye.
@ 02:09
li photo window_view: {?ira} this is what the window sees
li photo window_view: {?joel} This is what the window sees.
I| i'll never hold my hand still in my life, sorry
J| It is a little crooked. So was I.
date 2026-09-18

== block quiet @ 07:10
pillai: Dear residents. The lift is not a storage. There are two buckets now.
latha: They found each other 😍
raju: sir one is green one is blue

== nandu @ 08:20
okay show me. the whole team is in my kitchen. the team is me
me: It came at 2:09. {She} took it from the window in the corridor.
beat 2
oh
so that's what it looks like {hes}
* It looks almost normal.
    that's what makes me sick. it looks like the back of a hotel
* You can see the river.
    "at night it's louder"
i've been staring at it for an hour. i do sound, i'm useless with pictures. you look. what can we find on a map
puzzle spot window_spots "What the window sees"
    ask: Three things in this picture can be found on a map. Touch them.
    picture: window_view
    spot 0.2 0.3 0.13 "The bridge": Two rows of lights across the water. There are only two over this river. This one is far away, on the left.
    spot 0.78 0.2 0.13 "The temple on the hill": A golden point on a dark hill, on the other side. That side is Thailand.
    spot 0.5 0.55 0.13 "The water tower": On this side, close by: a tower with a blue belt and a white bird on it.
    hint: One of them crosses the river. One of them shines from above.
    hint: The third one is close, on this side of the water. Look for a bird.
    done: A bridge on the left. A temple on the right. And a tower with a white bird on it.
clue window_view "What the window sees" picture=window_view: On the left a bridge, far away. On the right a golden temple on a hill. Close by a water tower with a white bird.
a bird {hes}
me: A heron, I think. It stands on one leg.
so they have a LOGO
they have people locked in and somebody sat down and designed a logo
fact nandu: Gets angrier about the logo than about the wall.

// The team without the families.
== team @ 09:30
note: Marisa made a new group: "Not The Families Group". You, Nandu, Seban, Marisa.
marisa: The other group has 41 members and at least one pair of ears too many. In here we are four.
seban: IT IS A GOOD NAME
marisa: It is a description.
me: {li} sent a photo.
beat 2
I| seban: OF HERSELF?
I| me: No. Of what she sees.
I| seban: SHOW
J| marisa: Of himself?
J| me: No. Of what he sees.
J| marisa: Show me.
me photo window_view: From the window in the corridor. Last night.
note: For a while nobody writes anything. You can see that both of them are looking at it.
I| seban: SHE SEES WATER
I| seban: IT IS THE WRONG WATER BUT IT IS WATER
J| marisa: His hand shook. He never could hold a camera. All our family photos are of the floor.
J| marisa: It is a very good photo.
marisa: So. Point 1. Two bridges lead over this river. I have drawn a map.
marisa photo moei_map: Not to scale. I study law.
marisa: Point 2. If the bridge is far on the left and the temple is on the right, where does that window stand?
puzzle choose which_bank "Where is the window?"
    ask: From the window you see the bridge far on the left and the temple hill on the right, across the river. Which point is it?
    picture: moei_map
    - A, north of both bridges => From there the bridge would be on the right.
    - B, between the two bridges => From there one would see a bridge on each side.
    + C, south of both bridges => The bridge on the left, the hill on the right, the river in front.
    - D, on the temple side => From there one would not see the temple hill across the river.
    hint: Stand at each point in your mind and look across the river, towards Thailand.
    hint: Between the two bridges you would see one on each side.
    done: C. South of both bridges, where the river makes a bend.
marisa: C. South of both bridges. I get the same.
seban: HOW FAR
marisa: From here? 2,900 kilometres, more or less.
seban: I WILL TAKE THE BIKE
marisa: Seban.
seban: CHANDNI HAS DONE LADAKH
marisa: There are two countries in between, and one of them is having a war.
seban: I WILL GO AROUND
react nandu ❤️ "GO AROUND"
* Seban, we need you here. {seban+1}
    seban: HERE I AM ONLY LOUD
* Maybe not by bike.
    beat 2
    seban: BY WHAT THEN
beat 2
marisa: I have looked at flights. {hes}
marisa: There is one on Saturday. Two stops. It is not cheap. I have sold the plant.
me: The plastic plant?
marisa: No. That is evidence. I sold my grandmother's plant stand. She would say: finally.
seban: I HAVE NEVER BEEN IN A PLANE
marisa: I know. I booked the aisle for you, so that you can hold on to something.
fact marisa: Booked two tickets to the border without asking Seban first.
fact seban: Has never been in a plane.

// The one who sends us north.
== captain @ 11:05
Good morning my child. I have read the log. Slowly, like I promised. {?captain_has_log}
Good morning my child. I have been thinking about your log. {?kept_log}
How does it go with the families? Is there something new?
* We know where they are. Nearly. {+captain_told_place}
    beat 2
    So fast {hes}
    May I see it?
    me photo window_view: The view from their building.
    beat 3
    Hm. I know that country a little. In ninety nine we took a whole crew home that way.
    That does not look like Mae Sot to me, my child. The hills are wrong. I would say much further north.
* We're still looking.
    If you have pictures, show them to me. I know that country a little. In ninety nine we took a whole crew home that way.
    Most of these places are much further north than people think.
* How do you know that?
    beat 2
    Ships go to sea, but crews go home by bus. One learns the roads.
Don't send those young people to the wrong river. It would cost time, and time is what those children don't have.
me: I'll tell Marisa.
Do that. Gently. She has a sharp pen. {hes}
fact captain: Once brought a whole crew home through Mae Sot.
== marisa @ 11:20
me: The Captain says it's much further north.
He says that from a photo?
me: He's been there.
Then he knows that the temple on that hill is in every guidebook. I have it in front of me. Page 212.
beat 1
He is an old man. Old men like to be asked. I am not going to argue with him, I am going to the airport.
clue sent_north "Further north": The Captain looked at the picture and said: that is not Mae Sot, much further north. The temple is in every guidebook.

== kavitha @ 12:40
me: Inspector, we have the place.
Where.
me: On the other bank, south of both bridges. There's a water tower with a white heron.
beat 4
Who knows this?
* The four of us. And now you.
* The four of us, you, and the Captain. {?captain_told_place}
beat 2
Heron Park {hes}
me: You know it?
On paper it is a holiday village. I have known the name for two years. I have never had a picture.
beat 2
Good work. {hes}
note: Two words. You take a screenshot, for Nandu.
There is a woman on the other side. Mai. She has six beds, one boatman and no patience. I gave her your number.
Be polite. She has been doing this for eleven years.
fact kavitha: Has known the name Heron Park for two years. Nobody at her office wanted to hear it.

== mai @ 13:30
I am Mai. Who is this
* I'm {name}. Inspector Kavitha gave you my number.
    Which Kavitha
    me: Cyber crime. Types like a stapler.
    Ok. That one
* My friends are in Heron Park.
    Everybody has friends in Heron Park
many people write to me. some are family. some are from the park, they want to see who helps. so I test
* Test me.
* That makes sense.
what does your friend ask you every night
I| me: Something boring. {She} wants to hear the most boring thing of my day.
J| me: Whether I've eaten. And then what. And then what was in it.
beat 3
ok
park people don't say this. park people say "please madam save her"
send the picture
me photo window_view: This is the view.
beat 2
yes. block C. second floor. window at the end is over the kitchen
so your friend can smell my river {hes}
listen. I don't do hero. I do boat, bed, soup, paper. police on this side is ok. police on that side is not police
water is low now. good. when rain comes, no boat
* When does the rain come?
    September it thinks about it. October it comes
* How many have you brought over?
    312
    I don't count the others
* Who was the first one? {3g mai+1 +first_shoe}
    beat 2
    a boy. he came out of the river in the night. he had one shoe
    he stood in my kitchen and asked, where is the station please. very polite. there was water coming out of his sleeve
    I had a small restaurant then. four tables. I said, station is closed. sit
    he ate four bowls. then he slept on two chairs
    in the morning there came his friend. then the friend of the friend
    beat 2
    after one week I had no restaurant any more. I had six beds {hes}
    * Did he find the station?
        yes. he is a teacher now. he sends me a card every year. always with a train on it
    * And the shoe?
        mai photo one_shoe: it stands above the stove. so that I don't forget how many shoes people have when they come {pass}
        he didn't want it back. he said, one shoe is no use to anybody. I said, you don't know that
you find out how the day goes there. every hour. when they sleep, when the gate opens. then we talk
fact mai: Six beds, one boatman, no patience. 312 people.

// A day in there.
== li @ 15:10
script: Hello {name}! 🌸 Today is so hot! How is your Friday?
* Boring. Very, very boring. {li+1}
    script: {hes} Lucky 😊
* Long. I'm waiting for the evening.
    script: {hes} Me too 🙈
script: Tell me, what is your day like? From morning to night? I am curious 😊
me: You first. What's yours like?
script: {hes} Mine? Okay! 😄
script: At twelve we get up and they count us, haha, like in school!
script: At one there is rice 🍚
script: At four our coach walks around and gives us energy 💪
script: At nine there is soup, only ten minutes 🙈
script: At half past two I put my phone to bed 😴
script: And at half past three in the night the vegetable man comes, he is so loud! Every day, at the small gate, the third one 🥬
note: {She} tells it like somebody in a hotel. {She} has just given you everything that Mai asked for, in front of everybody.
* Sounds like a full day! {li+1}
    script: It is! 😊 And yours?
* The vegetable man. Poor you.
    script: He brings cabbage and takes away the old boxes 🥬 Then I sleep
coach: Good question, champ. People who know their day own their life. {hes}
beat 2
note: He has read it. He read all of it, and he liked it.
fact li: Can describe a prison so that even the guard likes it.
== nandu @ 15:32
{she} told you the whole timetable?
WITH VEGETABLES?
me: In front of him.
i want to be {her} when i grow up
okay. write it down in order. and put in what we know from the night
puzzle order park_day "A day at Heron Park"
    ask: Put the day in there in order. It begins at noon.
    - Get up. They count everybody
    - Rice
    - Coach walks between the tables
    - Soup, ten minutes
    - The wall restarts. Three minutes
    - The phones are locked away
    - The vegetable van, at the third gate
    hint: Their day begins at noon and ends in the morning.
    hint: The phones are put away about twenty minutes after the wall restarts.
    done: At half past two the phones are gone. At half past three the third gate opens for a van with cabbage. Nobody expects anything from anyone at that hour.
clue gate_three "Gate Three": Every night at half past three a van brings vegetables and takes away the old boxes. It is the only time the small gate opens.
me: Gate Three. At half past three. For cabbages.
so somebody who was a cabbage {hes}
me: Nandu.
i'm only saying. i've never heard of anybody checking a cabbage

== mai @ 16:05
me: We have the day. Every hour. There's a van with vegetables at half past three in the night, our time.
5 in the morning here. I know this van. driver is Ko Lwin. he has four daughters and debts
ok. now I talk to somebody. don't do anything. don't tell anybody
not your mother also
* Why does everybody mention my mother?
    because everybody tells their mother

== amma @ 19:40
Captain uncle says you look tired. How does he see that on a telephone. Amma
* He's guessing.
    He guesses well. Amma
* He worries.
    Everybody is worrying. I have stopped reading the newspaper, I have my own. Amma
I have put jasmine around the radio here also. The one in the shop. The flower lady in your group told me how long the string must be. Amma
me: You're talking to Selvi?
She sells flowers, I have a dead husband. We have things to talk about. Amma
beat 1
She is waiting for her boy's birthday. Tomorrow. Amma
* I know. He'll be twenty.
    A boy of twenty is still a baby with a big voice. Amma
* Be nice to her, Amma. {amma+1}
    I don't need to be told that. Amma
    I already sent her murukku. Twenty five. Amma
fact amma: Talks to Selvi on the phone, for hours.

== nandu @ 23:50
what are you going to wear
me: It's a CHAT.
i know. i'm asking anyway
* My good T-shirt.
    the black one? good. it makes you look like you have plans
* Nothing special.
    liar
you like {her} {hes}
* I don't even know what {she} looks like.
    that's not a no
* I like the three minutes. {nandu+1}
    that's the most honest and the most worrying answer
* Go to sleep.
    i'm a very light sleeper. tell me everything at 2:11

// 2:07
== li
window open
I| VEGETABLES
I| did you get the vegetables
J| The timetable. Did it arrive?
* Every hour of it. In front of him! {li+1}
    I| my heart was so loud i thought the next table can hear it
    J| He stood behind me and said "good content". I nearly laughed into my soup.
* You're unbelievable. {li+1}
    I| say that again slowly i'm in a good mood
    J| I know. Nobody here knows it. So please say it once more.
me: There's a woman on the other side. Mai. She has a boat.
beat 3
I| a boat {hes}
I| don't say it like that. so normal. "she has a boat"
J| A boat. {hes}
J| Do not write that word so quickly. I need to walk around it first.
@ 02:08
I| can i ask you something stupid
J| May I ask something foolish.
* Always. {li+1}
* We only do stupid things at 2:07.
I| when you think of me. do you see sofia {hes}
J| When you think of me, do you see Daniel? {hes}
* No. I see small letters. {?ira} {li+2}
    I| ayyo {hes}
* No. I see full stops. {?joel} {li+2}
    J| {hes}
    J| That is a very good answer.
* I don't know whom I see. {li+1}
    I| that's ok. me neither sometimes
    J| That is all right. In the mirror I also have to look twice.
* Sometimes. It's the only face I have.
    I| yeah {hes}
    J| Yes. That is what I thought. {hes}
I| i don't want to be her in your head
J| I do not want to be him in your head.
beat 2
I| ok. don't laugh. there's no light here and i cut my own hair with kitchen scissors
J| So. It is dark here, and I have not slept since October. Please take that into account.
beat 3
I| photo ira_face: this is me
J| photo joel_face: This is me.
beat 5
* [Look at the picture for a while]
beat 3
note: It is not a beautiful picture. It is dark and crooked, and the eyes are tired. You have never looked at a picture for so long.
I| say something
I| {name} say something, i have 50 seconds
J| You are quiet. {hes}
J| {name}? I have fifty seconds.
* There you are. {li+3 +there_you_are}
    beat 3
    I| {hes}
    I| ok
    I| ok that was the right thing {hes}
    J| {hes}
    beat 1
    J| I had prepared a joke. Now I do not need it.
* You look like you write. {li+2}
    I| falling over?
    me: Falling over. Yes.
    I| 🙈 no. no emojis. that one is hers. i mean i'm covering my face, for real
    J| With full stops?
    me: With full stops.
    J| Then it is a good likeness.
* Who cut your hair?! {?ira} {li+1}
    I| ME. with the scissors for chicken. it has layers, it's called despair
* When did you last sleep? {?joel} {li+1}
    J| In which year?
@ 02:09
I| now you
J| And you? If you want. Only if you want.
* [Send the balcony] {li+1}
    me photo balcony_light: I'm a coward with cameras. This is where I stand when I write to you.
    beat 2
    I| there it is {hes}
    I| the light is on
    me: The light is always on.
    J| There it is. {hes}
    J| The light is on.
    me: The light is always on.
    beat 1
    I| leave it on {hes}
    J| Then leave it on. Please.
* [Describe yourself]
    me: Hair: not decided. Eyes: two. At the moment smiling.
    I| at the moment smiling {hes}
    J| At the moment smiling. I keep that one.
I| goose night. don't show me to anyone
I| ok you can show seban. tell him i'm eating. I'M EATING {name} tell him that
J| Good knight. Show it to my sister. Tell her it is the light.
J| She will say it is not the light. Tell her anyway.
window close
script: Good night {name}! 🌸😴
seen "last seen today at 2:07 AM"
fact li: Has a face now. A tired one. The right one.

== nandu @ 02:11
AND {name}. it's 2:11. AND
I| me: She sent me a photo. Of herself.
J| me: He sent me a photo. Of himself.
beat 2
and {hes}
* And I don't know how to put the phone down.
    oh no
    oh it's THAT kind of photo
* And {she} looks tired. And real. {nandu+1}
    beat 2
    that's the best thing a face can look like
can i see {her}?
I| me: She said only Seban.
J| me: He said only Marisa.
respect
then describe the picture. i'm an audio person. what's in the room
note: You open the picture again. You make it bigger. You look past the face for the first time, at the dark corridor.
beat 3
me: A wall. A door. A pipe.
me: Nandu.
what
beat 2
me: There's somebody standing in the door.
end "Behind {her}, in the dark, somebody stood and watched {her} take the picture."
