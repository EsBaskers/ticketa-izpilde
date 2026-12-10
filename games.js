(function () {
  const W = 480;
  const H = 540;

  function roundRect(ctx, x, y, w, h, r) {
    ctx.beginPath();
    if (ctx.roundRect) ctx.roundRect(x, y, w, h, r);
    else ctx.rect(x, y, w, h);
  }

  function poster(canvas, gameId) {
    const ctx = canvas.getContext("2d");
    const w = canvas.width;
    const h = canvas.height;
    ctx.fillStyle = "#100c09";
    ctx.fillRect(0, 0, w, h);
    if (gameId === "1") posterRunner(ctx, w, h);
    else if (gameId === "2") posterBreakout(ctx, w, h);
    else posterSnake(ctx, w, h);
  }

  function posterRunner(ctx, w, h) {
    ctx.fillStyle = "#f4eadc";
    for (let i = 0; i < 18; i++) {
      ctx.globalAlpha = 0.35 + (i % 3) * 0.2;
      ctx.fillRect((i * 47) % w, (i * 29) % h, 2, 2);
    }
    ctx.globalAlpha = 1;
    ctx.fillStyle = "#8d8478";
    ctx.beginPath();
    ctx.arc(70, 50, 22, 0, Math.PI * 2);
    ctx.arc(250, 80, 16, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#ffb703";
    ctx.beginPath();
    ctx.arc(180, 46, 6, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#ffb703";
    ctx.beginPath();
    ctx.moveTo(w / 2, h - 70);
    ctx.lineTo(w / 2 - 16, h - 38);
    ctx.lineTo(w / 2 + 16, h - 38);
    ctx.fill();
  }

  function posterBreakout(ctx, w, h) {
    const colors = ["#4cc9f0", "#8fd18a", "#ffb703", "#f48c06", "#e85d04"];
    for (let row = 0; row < 5; row++) {
      for (let col = 0; col < 8; col++) {
        ctx.fillStyle = colors[row];
        roundRect(ctx, 16 + col * 37, 24 + row * 18, 32, 12, 3);
        ctx.fill();
      }
    }
    ctx.fillStyle = "#f4eadc";
    ctx.beginPath();
    ctx.arc(w / 2, h - 70, 6, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = "#ffb703";
    roundRect(ctx, w / 2 - 36, h - 42, 72, 10, 5);
    ctx.fill();
  }

  function posterSnake(ctx, w, h) {
    ctx.strokeStyle = "#2a211b";
    for (let x = 0; x <= w; x += 20) {
      ctx.beginPath();
      ctx.moveTo(x, 0);
      ctx.lineTo(x, h);
      ctx.stroke();
    }
    const body = [[6, 4], [5, 4], [4, 4], [4, 5], [4, 6], [5, 6], [6, 6], [7, 6]];
    body.forEach(([x, y], i) => {
      ctx.fillStyle = i === 0 ? "#d8f5c8" : "#8fd18a";
      roundRect(ctx, 40 + x * 20, 28 + y * 20, 16, 16, 4);
      ctx.fill();
    });
    ctx.fillStyle = "#ffb703";
    ctx.beginPath();
    ctx.arc(40 + 8 * 20 + 8, 28 + 4 * 20 + 8, 6, 0, Math.PI * 2);
    ctx.fill();
  }

  function startSnake(canvas, input, hooks) {
    const cols = 20;
    const rows = 22;
    const cell = 24;
    let snake = [{ x: 8, y: 11 }, { x: 7, y: 11 }, { x: 6, y: 11 }];
    let dir = { x: 1, y: 0 };
    let queued = { x: 1, y: 0 };
    let food = placeFood();
    let score = 0;
    let step = 0.16;
    let acc = 0;
    let last = performance.now();
    let alive = true;
    let raf = 0;

    function placeFood() {
      let spot;
      do {
        spot = { x: Math.floor(Math.random() * cols), y: Math.floor(Math.random() * rows) };
      } while (snake.some((part) => part.x === spot.x && part.y === spot.y));
      return spot;
    }

    function turn(name) {
      const next = { left: { x: -1, y: 0 }, right: { x: 1, y: 0 }, up: { x: 0, y: -1 }, down: { x: 0, y: 1 } }[name];
      if (!next) return;
      if (next.x === -dir.x && next.y === -dir.y) return;
      queued = next;
    }

    function tick() {
      dir = queued;
      const head = { x: snake[0].x + dir.x, y: snake[0].y + dir.y };
      const eating = head.x === food.x && head.y === food.y;
      const body = eating ? snake : snake.slice(0, -1);
      const hitWall = head.x < 0 || head.y < 0 || head.x >= cols || head.y >= rows;
      const hitSelf = body.some((part) => part.x === head.x && part.y === head.y);
      if (hitWall || hitSelf) {
        stop();
        hooks.end(score, "Čūska apstājās");
        return;
      }
      snake.unshift(head);
      if (eating) {
        score += 150;
        step = Math.max(0.06, step - 0.006);
        food = placeFood();
        hooks.hud(score);
      } else {
        snake.pop();
      }
    }

    function draw() {
      const ctx = canvas.getContext("2d");
      ctx.fillStyle = "#100c09";
      ctx.fillRect(0, 0, W, H);
      ctx.strokeStyle = "#241c16";
      ctx.lineWidth = 1;
      for (let x = 0; x <= cols; x++) {
        ctx.beginPath();
        ctx.moveTo(x * cell + 0.5, 6);
        ctx.lineTo(x * cell + 0.5, 6 + rows * cell);
        ctx.stroke();
      }
      for (let y = 0; y <= rows; y++) {
        ctx.beginPath();
        ctx.moveTo(0, 6 + y * cell + 0.5);
        ctx.lineTo(cols * cell, 6 + y * cell + 0.5);
        ctx.stroke();
      }
      ctx.fillStyle = "#ffb703";
      ctx.beginPath();
      ctx.arc(food.x * cell + cell / 2, 6 + food.y * cell + cell / 2, 7, 0, Math.PI * 2);
      ctx.fill();
      snake.forEach((part, i) => {
        ctx.fillStyle = i === 0 ? "#e7ffd8" : "#8fd18a";
        roundRect(ctx, part.x * cell + 2, 6 + part.y * cell + 2, cell - 4, cell - 4, 5);
        ctx.fill();
      });
    }

    function frame(now) {
      if (!alive) return;
      const presses = input.take();
      presses.forEach(turn);
      acc += Math.min(0.05, (now - last) / 1000);
      last = now;
      let guard = 0;
      while (acc >= step && alive && guard < 3) {
        acc -= step;
        guard += 1;
        tick();
      }
      if (!alive) return;
      draw();
      raf = requestAnimationFrame(frame);
    }

    function stop() {
      alive = false;
      cancelAnimationFrame(raf);
    }

    hooks.hud(0);
    draw();
    raf = requestAnimationFrame(frame);
    return stop;
  }

  function startBreakout(canvas, input, hooks) {
    const colors = ["#4cc9f0", "#8fd18a", "#ffb703", "#f48c06", "#e85d04"];
    const points = [320, 240, 180, 120, 80];
    const bricks = [];
    for (let row = 0; row < 5; row++) {
      for (let col = 0; col < 9; col++) {
        bricks.push({
          x: 18 + col * 50,
          y: 28 + row * 24,
          w: 46,
          h: 16,
          color: colors[row],
          points: points[row],
          alive: true,
        });
      }
    }
    const paddle = { x: W / 2 - 48, y: H - 36, w: 96, h: 12 };
    const ball = { x: W / 2, y: paddle.y - 10, r: 7, vx: 220, vy: -280 };
    let held = true;
    let score = 0;
    let alive = true;
    let last = performance.now();
    let raf = 0;

    function bounceBrick(brick) {
      const prevX = ball.x - ball.vx * 0.016;
      const prevY = ball.y - ball.vy * 0.016;
      const fromSide = prevX < brick.x || prevX > brick.x + brick.w;
      const fromTop = prevY < brick.y || prevY > brick.y + brick.h;
      if (fromSide && !fromTop) ball.vx *= -1;
      else if (fromTop && !fromSide) ball.vy *= -1;
      else {
        ball.vx *= -1;
        ball.vy *= -1;
      }
    }

    function hits(brick) {
      const cx = Math.max(brick.x, Math.min(ball.x, brick.x + brick.w));
      const cy = Math.max(brick.y, Math.min(ball.y, brick.y + brick.h));
      const dx = ball.x - cx;
      const dy = ball.y - cy;
      return dx * dx + dy * dy <= ball.r * ball.r;
    }

    function update(dt) {
      const presses = input.take();
      if (presses.includes("action") || presses.includes("up")) held = false;
      let axis = 0;
      if (input.held.left) axis -= 1;
      if (input.held.right) axis += 1;
      if (input.held.left || input.held.right || input.pointerX == null || !input.pointerInside) {
        paddle.x += axis * 460 * dt;
      } else {
        paddle.x = input.pointerX - paddle.w / 2;
      }
      paddle.x = Math.max(8, Math.min(W - paddle.w - 8, paddle.x));
      if (held) {
        ball.x = paddle.x + paddle.w / 2;
        ball.y = paddle.y - ball.r - 2;
        ball.vy = -Math.abs(ball.vy);
        return;
      }
      ball.x += ball.vx * dt;
      ball.y += ball.vy * dt;
      if (ball.x < ball.r) {
        ball.x = ball.r;
        ball.vx = Math.abs(ball.vx);
      }
      if (ball.x > W - ball.r) {
        ball.x = W - ball.r;
        ball.vx = -Math.abs(ball.vx);
      }
      if (ball.y < ball.r) {
        ball.y = ball.r;
        ball.vy = Math.abs(ball.vy);
      }
      if (ball.vy > 0 && ball.y + ball.r >= paddle.y && ball.y <= paddle.y + paddle.h && ball.x >= paddle.x && ball.x <= paddle.x + paddle.w) {
        const hit = (ball.x - (paddle.x + paddle.w / 2)) / (paddle.w / 2);
        ball.vy = -Math.abs(ball.vy);
        ball.vx = hit * 320;
        ball.y = paddle.y - ball.r - 1;
      }
      for (const brick of bricks) {
        if (!brick.alive || !hits(brick)) continue;
        brick.alive = false;
        score += brick.points;
        hooks.hud(score);
        bounceBrick(brick);
        break;
      }
      if (bricks.every((brick) => !brick.alive)) {
        stop();
        hooks.end(score, "Siena tīra");
        return;
      }
      if (ball.y > H + ball.r) {
        stop();
        hooks.end(score, "Bumba garām");
      }
    }

    function draw() {
      const ctx = canvas.getContext("2d");
      ctx.fillStyle = "#100c09";
      ctx.fillRect(0, 0, W, H);
      bricks.forEach((brick) => {
        if (!brick.alive) return;
        ctx.fillStyle = brick.color;
        roundRect(ctx, brick.x, brick.y, brick.w, brick.h, 4);
        ctx.fill();
      });
      ctx.fillStyle = "#ffb703";
      roundRect(ctx, paddle.x, paddle.y, paddle.w, paddle.h, 6);
      ctx.fill();
      ctx.fillStyle = "#f4eadc";
      ctx.beginPath();
      ctx.arc(ball.x, ball.y, ball.r, 0, Math.PI * 2);
      ctx.fill();
      if (held) {
        ctx.fillStyle = "#b5a38f";
        ctx.font = "16px Segoe UI";
        ctx.textAlign = "center";
        ctx.fillText("Atstarpe vai Sākt", W / 2, H / 2);
      }
    }

    function frame(now) {
      if (!alive) return;
      const dt = Math.min(0.032, (now - last) / 1000);
      last = now;
      update(dt);
      if (!alive) return;
      draw();
      raf = requestAnimationFrame(frame);
    }

    function stop() {
      alive = false;
      cancelAnimationFrame(raf);
    }

    hooks.hud(0);
    draw();
    raf = requestAnimationFrame(frame);
    return stop;
  }

  function startRunner(canvas, input, hooks) {
    const player = { x: W / 2, y: H - 78, r: 13 };
    const rocks = [];
    const gems = [];
    const stars = Array.from({ length: 40 }, () => ({
      x: Math.random() * W,
      y: Math.random() * H,
      s: Math.random() * 2 + 0.5,
      v: 40 + Math.random() * 80,
    }));
    let distance = 0;
    let gemsGot = 0;
    let spawnIn = 0.8;
    let alive = true;
    let last = performance.now();
    let elapsed = 0;
    let raf = 0;

    function score() {
      return Math.floor(elapsed * 160) + gemsGot * 200;
    }

    function spawn() {
      const r = 16 + Math.random() * 12;
      rocks.push({
        x: r + Math.random() * (W - r * 2),
        y: -r - 4,
        r,
      });
      if (Math.random() < 0.55) {
        gems.push({
          x: 24 + Math.random() * (W - 48),
          y: -80 - Math.random() * 120,
          r: 7,
        });
      }
    }

    function hit(a, b, extra) {
      const dx = a.x - b.x;
      const dy = a.y - b.y;
      const rr = a.r + b.r - extra;
      return dx * dx + dy * dy < rr * rr;
    }

    function update(dt) {
      input.take();
      elapsed += dt;
      let axis = 0;
      if (input.held.left) axis -= 1;
      if (input.held.right) axis += 1;
      if (input.held.left || input.held.right || input.pointerX == null || !input.pointerInside) {
        player.x += axis * 340 * dt;
      } else {
        player.x = input.pointerX;
      }
      player.x = Math.max(20, Math.min(W - 20, player.x));
      const speed = Math.min(460, 170 + elapsed * 9);
      distance += speed * dt;
      spawnIn -= dt;
      if (spawnIn <= 0) {
        spawn();
        spawnIn = Math.max(0.38, 1.05 - elapsed * 0.012);
      }
      for (const star of stars) {
        star.y += star.v * dt * (speed / 170);
        if (star.y > H) {
          star.y = 0;
          star.x = Math.random() * W;
        }
      }
      for (const rock of rocks) rock.y += speed * dt;
      for (const gem of gems) gem.y += speed * dt;
      for (let i = rocks.length - 1; i >= 0; i--) {
        if (hit(player, rocks[i], 4)) {
          stop();
          hooks.end(score(), "Sadursme");
          return;
        }
        if (rocks[i].y - rocks[i].r > H) rocks.splice(i, 1);
      }
      for (let i = gems.length - 1; i >= 0; i--) {
        if (hit(player, gems[i], 0)) {
          gemsGot += 1;
          gems.splice(i, 1);
          continue;
        }
        if (gems[i].y > H + 20) gems.splice(i, 1);
      }
      hooks.hud(score());
    }

    function draw() {
      const ctx = canvas.getContext("2d");
      ctx.fillStyle = "#100c09";
      ctx.fillRect(0, 0, W, H);
      ctx.fillStyle = "#f4eadc";
      stars.forEach((star) => {
        ctx.globalAlpha = 0.45;
        ctx.fillRect(star.x, star.y, star.s, star.s);
      });
      ctx.globalAlpha = 1;
      ctx.fillStyle = "#ffb703";
      gems.forEach((gem) => {
        ctx.beginPath();
        ctx.arc(gem.x, gem.y, gem.r, 0, Math.PI * 2);
        ctx.fill();
      });
      ctx.fillStyle = "#8d8478";
      rocks.forEach((rock) => {
        ctx.beginPath();
        ctx.arc(rock.x, rock.y, rock.r, 0, Math.PI * 2);
        ctx.fill();
        ctx.strokeStyle = "#5c564e";
        ctx.stroke();
      });
      ctx.fillStyle = "#ffb703";
      ctx.beginPath();
      ctx.moveTo(player.x, player.y - 18);
      ctx.lineTo(player.x - 16, player.y + 14);
      ctx.lineTo(player.x + 16, player.y + 14);
      ctx.closePath();
      ctx.fill();
      ctx.fillStyle = "#e85d04";
      ctx.fillRect(player.x - 5, player.y + 14, 10, 6);
    }

    function frame(now) {
      if (!alive) return;
      const dt = Math.min(0.032, (now - last) / 1000);
      last = now;
      update(dt);
      if (!alive) return;
      draw();
      raf = requestAnimationFrame(frame);
    }

    function stop() {
      alive = false;
      cancelAnimationFrame(raf);
    }

    hooks.hud(0);
    draw();
    raf = requestAnimationFrame(frame);
    return stop;
  }

  window.Games = {
    poster,
    start(id, canvas, input, hooks) {
      if (id === 1) return startRunner(canvas, input, hooks);
      if (id === 2) return startBreakout(canvas, input, hooks);
      return startSnake(canvas, input, hooks);
    },
  };
})();
